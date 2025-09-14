import Foundation
import NIOCore
import NIOSSH
import Logging
import NIO
import NIOFoundationCompat

public enum SSHClientError: Error {
    case connectionFailed(String)
    case authenticationFailed(String)
    case commandExecutionFailed(String)
    case channelCreationFailed(String)
    case timeout
    case invalidHost
    case invalidCredentials
}

public struct SSHConnectionConfig: Sendable {
    public let host: String
    public let port: Int
    public let username: String
    public let password: String
    public let timeout: TimeInterval
    
    public init(host: String, port: Int = 22, username: String, password: String, timeout: TimeInterval = 30.0) {
        self.host = host
        self.port = port
        self.username = username
        self.password = password
        self.timeout = timeout
    }
}

public struct SSHCommandResult: Sendable {
    public let command: String
    public let output: String
    public let exitCode: Int
    public let executionTime: TimeInterval
    
    public init(command: String, output: String, exitCode: Int, executionTime: TimeInterval) {
        self.command = command
        self.output = output
        self.exitCode = exitCode
        self.executionTime = executionTime
    }
}

public final class SSHClient {
    private static let sharedEventLoopGroup = MultiThreadedEventLoopGroup(numberOfThreads: System.coreCount)
    private let eventLoopGroup: EventLoopGroup
    private let logger: Logger
    private var bootstrap: ClientBootstrap?
    private var channel: Channel?
    
    public init(logger: Logger = Logger(label: "com.remotecommand.ssh")) {
        self.eventLoopGroup = SSHClient.sharedEventLoopGroup
        self.logger = logger
    }
    
    deinit {
        // The shared EventLoopGroup is managed separately and should not be shut down here.
    }
    
    public static func shutdown() {
        do {
            try sharedEventLoopGroup.syncShutdownGracefully()
        } catch {
            // Log this error appropriately
            print("Error shutting down shared EventLoopGroup: \(error)")
        }
    }
    
    public func executeCommand(_ command: String, config: SSHConnectionConfig) async throws -> SSHCommandResult {
        let startTime = Date()
        
        logger.info("Connecting to \(config.host):\(config.port)")
        
        let (channel, sshHandler) = try await createSSHHandler(config: config)
        
        let result: (output: String, exitCode: Int)
        
        do {
            result = try await withTaskCancellationHandler {
                try await executeCommandOnChannel(command, channel: channel, sshHandler: sshHandler, config: config)
            } onCancel: {
                Task {
                    try? await channel.close()
                }
            }
        } catch {
            try? await channel.close()
            throw error
        }
        
        try? await channel.close()
        
        let executionTime = Date().timeIntervalSince(startTime)
        
        logger.info("Command executed in \(executionTime)s")
        
        return SSHCommandResult(
            command: command,
            output: result.output,
            exitCode: result.exitCode,
            executionTime: executionTime
        )
    }
    
    private func createSSHHandler(config: SSHConnectionConfig) async throws -> (Channel, NIOSSHHandler) {
        let promise = eventLoopGroup.next().makePromise(of: NIOSSHHandler.self)
        
        let bootstrap = ClientBootstrap(group: eventLoopGroup)
            .channelInitializer { channel in
                let sshConfig = SSHClientConfiguration(
                    userAuthDelegate: PasswordAuthDelegate(username: config.username, password: config.password),
                    serverAuthDelegate: AcceptAllServerAuthDelegate()
                )
                
                let sshHandler = NIOSSHHandler(role: .client(sshConfig), allocator: channel.allocator, inboundChildChannelInitializer: nil)
                
                promise.succeed(sshHandler)
                return channel.pipeline.addHandler(sshHandler)
            }
            .channelOption(ChannelOptions.socket(SocketOptionLevel(SOL_SOCKET), SO_REUSEADDR), value: 1)
            .channelOption(ChannelOptions.socket(SocketOptionLevel(IPPROTO_TCP), TCP_NODELAY), value: 1)

        do {
            let channel = try await bootstrap.connect(host: config.host, port: config.port).get()
            let sshHandler = try await promise.futureResult.get()
            return (channel, sshHandler)
        } catch {
            promise.fail(error)
            throw error
        }
    }
    
    private func executeCommandOnChannel(_ command: String, channel: Channel, sshHandler: NIOSSHHandler, config: SSHConnectionConfig) async throws -> (output: String, exitCode: Int) {
        let resultPromise = channel.eventLoop.makePromise(of: (String, Int).self)
        let childChannelPromise = channel.eventLoop.makePromise(of: Channel.self)
        
        // Create session channel
        sshHandler.createChannel(childChannelPromise) { childChannel, channelType in
            guard channelType == .session else {
                return channel.eventLoop.makeFailedFuture(SSHClientError.channelCreationFailed("Expected session channel"))
            }
            return childChannel.pipeline.addHandler(ExecChannelHandler(command: command, resultPromise: resultPromise, logger: self.logger))
        }
        
        do {
            let child = try await childChannelPromise.futureResult.get()
            // Wait for the result AND ensure channel fully closes to collect all data
            let (output, code) = try await resultPromise.futureResult.get()
            try? await child.closeFuture.get()
            return (output, code)
        } catch let error as SSHClientError {
            throw error
        } catch {
            throw SSHClientError.commandExecutionFailed(error.localizedDescription)
        }
    }
    
    public func disconnect() async throws {
        // This is now a no-op, connections are managed per-command.
    }
}

// MARK: - Authentication Delegates

private final class PasswordAuthDelegate: NIOSSHClientUserAuthenticationDelegate {
    let username: String
    let password: String
    
    init(username: String, password: String) {
        self.username = username
        self.password = password
    }
    
    nonisolated func nextAuthenticationType(availableMethods: NIOSSHAvailableUserAuthenticationMethods, nextChallengePromise: EventLoopPromise<NIOSSHUserAuthenticationOffer?>) {
        if availableMethods.contains(.password) {
            let offer = NIOSSHUserAuthenticationOffer(username: username, serviceName: "ssh-connection", offer: .password(.init(password: password)))
            nextChallengePromise.succeed(offer)
        } else {
            nextChallengePromise.fail(SSHClientError.authenticationFailed("Password authentication not available"))
        }
    }
}

private final class AcceptAllServerAuthDelegate: NIOSSHClientServerAuthenticationDelegate {
    nonisolated func validateHostKey(hostKey: NIOSSHPublicKey, validationCompletePromise: EventLoopPromise<Void>) {
        // For testing purposes, accept all host keys
        // In production, you should validate the host key properly
        validationCompletePromise.succeed(())
    }
}

// MARK: - Channel Handler

private final class ExecChannelHandler: ChannelInboundHandler {
    typealias InboundIn = SSHChannelData
    typealias OutboundOut = SSHChannelData

    private let command: String
    private let resultPromise: EventLoopPromise<(String, Int)>
    private var outputData = Data()
    private var exitCode: Int? = nil
    private var completed = false
    private let logger: Logger

    init(command: String, resultPromise: EventLoopPromise<(String, Int)>, logger: Logger = Logger(label: "com.remotecommand.ssh.exec")) {
        self.command = command
        self.resultPromise = resultPromise
        self.logger = logger
    }

    func channelActive(context: ChannelHandlerContext) {
        logger.debug("Exec channel active, sending command: \(command)")
        let execRequest = SSHChannelRequestEvent.ExecRequest(command: command, wantReply: true)
        context.triggerUserOutboundEvent(execRequest, promise: nil)
    }

    func channelRead(context: ChannelHandlerContext, data: NIOAny) {
        let channelData = self.unwrapInboundIn(data)
        switch channelData.type {
        case .channel, .stdErr:
            if case .byteBuffer(var buffer) = channelData.data {
                if let chunk = buffer.readData(length: buffer.readableBytes) {
                    outputData.append(chunk)
                    logger.debug("Read \(chunk.count) bytes (total: \(outputData.count))")
                }
            }
        default:
            break
        }
    }

    func userInboundEventTriggered(context: ChannelHandlerContext, event: Any) {
        switch event {
        case let e as SSHChannelRequestEvent.ExitStatus:
            exitCode = Int(e.exitStatus)
            logger.debug("Received exit status: \(exitCode!)")
        default:
            context.fireUserInboundEventTriggered(event)
        }
    }

    func channelInactive(context: ChannelHandlerContext) {
        guard !completed else { return }
        let output = String(data: outputData, encoding: .utf8) ?? ""
        let code = exitCode ?? -1
        logger.debug("Channel inactive; completing promise with exitCode=\(code), bytes=\(outputData.count)")
        resultPromise.succeed((output, code))
        completed = true
    }

    func errorCaught(context: ChannelHandlerContext, error: Error) {
        logger.error("Exec channel error: \(String(describing: error))")
        if !completed {
            resultPromise.fail(error)
            completed = true
        }
        context.close(promise: nil)
    }
}
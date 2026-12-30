import Foundation
import Logging
import NIOCore
import NIOFoundationCompat
import NIOPosix
import NIOSSH
import RemoteExecuteKit

/// Live SwiftNIO SSH transport implementing TOFU host-key verification, deadlines, and bounded streams.
final class LiveSSHClient: SSHCommandExecuting, Sendable {
    typealias LogSink = @Sendable (DiagnosticLogLevel, String) -> Void

    private static let sharedEventLoopGroup = MultiThreadedEventLoopGroup(numberOfThreads: 1)

    private let knownHostStore: KnownHostStore
    private let logger: Logger
    private let logSink: LogSink?

    init(
        knownHostStore: KnownHostStore = KnownHostStore(
            fileURL: AtomicJSONFile.appSupportFile(named: "known_hosts.json")
        ),
        logger: Logger = Logger(label: "plus.agility.RemoteExecute.ssh"),
        logSink: LogSink? = nil
    ) {
        self.knownHostStore = knownHostStore
        self.logger = logger
        self.logSink = logSink
    }

    func executeCommand(_ command: String, config: SSHConnectionConfig) async throws -> SSHCommandResult {
        let startTime = Date()
        let trustRecorder = TrustVerificationRecorder()
        let timeoutSeconds = max(1, Int(config.timeout.rounded(.up)))
        let eventLoop = Self.sharedEventLoopGroup.next()
        let activeChannel = ChannelBox()

        emit(.info, "Connecting to \(config.endpointKey)")

        let rawOutput = try await withTaskCancellationHandler {
            try await withThrowingTaskGroup(of: RawExecOutput.self) { group in
                group.addTask {
                    try await self.runSSHOperation(
                        command: command,
                        config: config,
                        eventLoop: eventLoop,
                        trustRecorder: trustRecorder,
                        activeChannel: activeChannel
                    )
                }
                group.addTask {
                    try await Task.sleep(for: .seconds(config.timeout))
                    throw SSHClientError.timeout(seconds: timeoutSeconds)
                }
                guard let first = try await group.next() else {
                    throw SSHClientError.cancelled
                }
                group.cancelAll()
                return first
            }
        } onCancel: {
            activeChannel.close()
        }

        activeChannel.close()
        let duration = Date().timeIntervalSince(startTime)
        let trust = trustRecorder.snapshot()
        emit(.info, "Command completed on \(config.endpointKey) with exit \(rawOutput.exitCode)")

        return SSHCommandResult(
            command: command,
            stdout: rawOutput.stdout.text,
            stderr: rawOutput.stderr.text,
            exitCode: rawOutput.exitCode,
            executionTime: duration,
            hostFingerprint: trust?.entry.fingerprint,
            hostTrustStatus: trust?.trustStatus,
            wasTruncated: rawOutput.stdout.wasTruncated || rawOutput.stderr.wasTruncated
        )
    }

    private func runSSHOperation(
        command: String,
        config: SSHConnectionConfig,
        eventLoop: EventLoop,
        trustRecorder: TrustVerificationRecorder,
        activeChannel: ChannelBox
    ) async throws -> RawExecOutput {
        let serverAuthDelegate = TOFUServerAuthDelegate(
            host: config.host,
            port: config.port,
            knownHostStore: knownHostStore,
            recorder: trustRecorder,
            emit: { [weak self] level, message in self?.emit(level, message) }
        )
        let userAuthDelegate = PasswordAuthDelegate(username: config.username, password: config.password)
        let bootstrap = ClientBootstrap(group: eventLoop)
            .channelInitializer { channel in
                let sshConfig = SSHClientConfiguration(
                    userAuthDelegate: userAuthDelegate,
                    serverAuthDelegate: serverAuthDelegate
                )
                let sshHandler = NIOSSHHandler(
                    role: .client(sshConfig),
                    allocator: channel.allocator,
                    inboundChildChannelInitializer: nil
                )
                do {
                    try channel.pipeline.syncOperations.addHandler(sshHandler)
                    return channel.eventLoop.makeSucceededVoidFuture()
                } catch {
                    return channel.eventLoop.makeFailedFuture(error)
                }
            }
            .channelOption(ChannelOptions.socket(SocketOptionLevel(SOL_SOCKET), SO_REUSEADDR), value: 1)
            .channelOption(ChannelOptions.socket(SocketOptionLevel(IPPROTO_TCP), TCP_NODELAY), value: 1)

        let channel = try await connect(bootstrap: bootstrap, config: config, trustRecorder: trustRecorder)
        activeChannel.set(channel)
        if Task.isCancelled {
            activeChannel.close()
            throw SSHClientError.cancelled
        }

        do {
            return try await executeOnChannel(command: command, channel: channel, trustRecorder: trustRecorder)
        } catch {
            try? await channel.close()
            throw error
        }
    }

    private func connect(
        bootstrap: ClientBootstrap,
        config: SSHConnectionConfig,
        trustRecorder: TrustVerificationRecorder
    ) async throws -> Channel {
        do {
            return try await bootstrap.connect(host: config.host, port: config.port).get()
        } catch let error as SSHClientError {
            throw error
        } catch {
            throw trustRecorder.mismatchError() ?? SSHClientError.connectionFailed(error.localizedDescription)
        }
    }

    private func executeOnChannel(
        command: String,
        channel: Channel,
        trustRecorder: TrustVerificationRecorder
    ) async throws -> RawExecOutput {
        let resultPromise = channel.eventLoop.makePromise(of: RawExecOutput.self)
        let childChannelPromise = channel.eventLoop.makePromise(of: Channel.self)
        let logger = logger

        // Stay on channel.eventLoop so NIOSSHHandler never crosses a Sendable boundary.
        let dispatchFuture = channel.eventLoop.submit {
            try channel.pipeline.syncOperations.handler(type: NIOSSHHandler.self)
        }.flatMap { sshHandler -> EventLoopFuture<Channel> in
            sshHandler.createChannel(childChannelPromise) { childChannel, channelType in
                guard channelType == .session else {
                    return childChannel.eventLoop.makeFailedFuture(
                        SSHClientError.channelCreationFailed("Expected session channel.")
                    )
                }
                let handler = ExecChannelHandler(command: command, resultPromise: resultPromise, logger: logger)
                do {
                    try childChannel.pipeline.syncOperations.addHandler(handler)
                    return childChannel.eventLoop.makeSucceededVoidFuture()
                } catch {
                    return childChannel.eventLoop.makeFailedFuture(error)
                }
            }
            return childChannelPromise.futureResult
        }

        do {
            let child = try await dispatchFuture.get()
            let result = try await resultPromise.futureResult.get()
            try? await child.closeFuture.get()
            return result
        } catch let error as SSHClientError {
            throw error
        } catch {
            throw trustRecorder.mismatchError() ?? Self.mapExecutionError(error)
        }
    }

    private func emit(_ level: DiagnosticLogLevel, _ message: String) {
        switch level {
        case .debug: logger.debug("\(message)")
        case .info: logger.info("\(message)")
        case .warning: logger.warning("\(message)")
        case .error: logger.error("\(message)")
        }
        logSink?(level, message)
    }

    private static func mapExecutionError(_ error: Error) -> SSHClientError {
        if let sshError = error as? SSHClientError { return sshError }
        if let nioSSHError = error as? NIOSSHError {
            let description = String(describing: nioSSHError)
            return description.localizedCaseInsensitiveContains("auth")
                ? .authenticationFailed(description)
                : .commandExecutionFailed(description)
        }
        return .commandExecutionFailed(error.localizedDescription)
    }
}

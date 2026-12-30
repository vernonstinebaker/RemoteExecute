import CryptoKit
import Foundation
import Logging
import NIOCore
import NIOFoundationCompat
import NIOSSH
import RemoteExecuteKit

struct RawExecOutput: Sendable {
    let stdout: ProcessedOutput
    let stderr: ProcessedOutput
    let exitCode: Int
}

final class ChannelBox: @unchecked Sendable {
    private let lock = NSLock()
    private var channel: Channel?

    func set(_ channel: Channel) {
        lock.withLock { self.channel = channel }
    }

    func close() {
        let current = lock.withLock { () -> Channel? in
            let existing = channel
            channel = nil
            return existing
        }
        current?.close(promise: nil)
    }
}

final class TrustVerificationRecorder: @unchecked Sendable {
    private let lock = NSLock()
    private var result: HostKeyVerificationResult?
    private var mismatch: SSHClientError?

    func record(_ verification: HostKeyVerificationResult) {
        lock.withLock { result = verification }
    }

    func recordMismatch(_ error: SSHClientError) {
        lock.withLock { mismatch = error }
    }

    func snapshot() -> HostKeyVerificationResult? {
        lock.withLock { result }
    }

    func mismatchError() -> SSHClientError? {
        lock.withLock { mismatch }
    }
}

final class PasswordAuthDelegate: NIOSSHClientUserAuthenticationDelegate, Sendable {
    private let username: String
    private let password: String

    init(username: String, password: String) {
        self.username = username
        self.password = password
    }

    nonisolated func nextAuthenticationType(
        availableMethods: NIOSSHAvailableUserAuthenticationMethods,
        nextChallengePromise: EventLoopPromise<NIOSSHUserAuthenticationOffer?>
    ) {
        if availableMethods.contains(.password) {
            let offer = NIOSSHUserAuthenticationOffer(
                username: username,
                serviceName: "ssh-connection",
                offer: .password(.init(password: password))
            )
            nextChallengePromise.succeed(offer)
        } else {
            nextChallengePromise.fail(
                SSHClientError.authenticationFailed("Password authentication is not offered by this server.")
            )
        }
    }
}

final class TOFUServerAuthDelegate: NIOSSHClientServerAuthenticationDelegate, Sendable {
    private let host: String
    private let port: Int
    private let knownHostStore: KnownHostStore
    private let recorder: TrustVerificationRecorder
    private let emit: @Sendable (DiagnosticLogLevel, String) -> Void

    init(
        host: String,
        port: Int,
        knownHostStore: KnownHostStore,
        recorder: TrustVerificationRecorder,
        emit: @escaping @Sendable (DiagnosticLogLevel, String) -> Void
    ) {
        self.host = host
        self.port = port
        self.knownHostStore = knownHostStore
        self.recorder = recorder
        self.emit = emit
    }

    nonisolated func validateHostKey(hostKey: NIOSSHPublicKey, validationCompletePromise: EventLoopPromise<Void>) {
        let openSSH = String(openSSHPublicKey: hostKey)
        let components = openSSH.split(separator: " ", maxSplits: 1, omittingEmptySubsequences: true)
        let algorithm = components.first.map(String.init) ?? "unknown"
        let keyData = components.count > 1 ? (Data(base64Encoded: String(components[1])) ?? Data()) : Data()
        let digest = SHA256.hash(data: keyData)
        let fingerprint = "SHA256:" + Data(digest).base64EncodedString().replacingOccurrences(of: "=", with: "")

        Task {
            do {
                let verification = try await knownHostStore.verify(
                    host: host,
                    port: port,
                    fingerprint: fingerprint,
                    algorithm: algorithm
                )
                recorder.record(verification)
                emit(.debug, "\(verification.trustStatus.label): \(fingerprint)")
                validationCompletePromise.succeed(())
            } catch let error as SSHClientError {
                recorder.recordMismatch(error)
                emit(.warning, "Host key mismatch rejected for \(host):\(port)")
                validationCompletePromise.fail(error)
            } catch {
                emit(.error, "Host key verification error: \(error.localizedDescription)")
                validationCompletePromise.fail(error)
            }
        }
    }
}

final class ExecChannelHandler: ChannelInboundHandler {
    typealias InboundIn = SSHChannelData
    typealias OutboundOut = SSHChannelData

    private let command: String
    private let resultPromise: EventLoopPromise<RawExecOutput>
    private let logger: Logger
    private var stdoutBuffer = BoundedOutputBuffer()
    private var stderrBuffer = BoundedOutputBuffer()
    private var exitCode: Int?
    private var completed = false

    init(command: String, resultPromise: EventLoopPromise<RawExecOutput>, logger: Logger) {
        self.command = command
        self.resultPromise = resultPromise
        self.logger = logger
    }

    func channelActive(context: ChannelHandlerContext) {
        logger.debug("Exec channel active; dispatching command")
        let execRequest = SSHChannelRequestEvent.ExecRequest(command: command, wantReply: true)
        context.triggerUserOutboundEvent(execRequest, promise: nil)
    }

    func channelRead(context: ChannelHandlerContext, data: NIOAny) {
        let channelData = unwrapInboundIn(data)
        guard
            case var .byteBuffer(buffer) = channelData.data,
            let chunk = buffer.readData(length: buffer.readableBytes) else
        {
            return
        }
        switch channelData.type {
        case .channel: stdoutBuffer.append(chunk)
        case .stdErr: stderrBuffer.append(chunk)
        default: break
        }
    }

    func userInboundEventTriggered(context: ChannelHandlerContext, event: Any) {
        if let exitEvent = event as? SSHChannelRequestEvent.ExitStatus {
            exitCode = Int(exitEvent.exitStatus)
            logger.debug("Received SSH exit status: \(exitEvent.exitStatus)")
        } else {
            context.fireUserInboundEventTriggered(event)
        }
    }

    func channelInactive(context: ChannelHandlerContext) {
        guard !completed else { return }
        completed = true
        let output = RawExecOutput(
            stdout: stdoutBuffer.finalize(),
            stderr: stderrBuffer.finalize(),
            exitCode: exitCode ?? -1
        )
        resultPromise.succeed(output)
    }

    func errorCaught(context: ChannelHandlerContext, error: Error) {
        logger.error("Exec channel error: \(String(describing: error))")
        if !completed {
            completed = true
            resultPromise.fail(error)
        }
        context.close(promise: nil)
    }
}

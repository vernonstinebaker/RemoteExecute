import Foundation

/// Deterministic fake SSH client driven by synthetic fixtures for tests and offline UI previews.
public struct DemoSSHClient: SSHCommandExecuting {
    public enum Scenario: String, Sendable {
        case success
        case stderrWarning
        case nonZeroExit
        case authFailure
        case connectionRefused
        case timeout
        case hostKeyMismatch
        case truncated
    }

    public let scenario: Scenario
    public let artificialDelay: Duration

    public init(scenario: Scenario = .success, artificialDelay: Duration = .milliseconds(250)) {
        self.scenario = scenario
        self.artificialDelay = artificialDelay
    }

    public func executeCommand(_ command: String, config: SSHConnectionConfig) async throws -> SSHCommandResult {
        if artificialDelay > .zero {
            try await Task.sleep(for: artificialDelay)
        }
        try Task.checkCancellation()

        switch scenario {
        case .success:
            return SSHCommandResult(
                command: command,
                stdout: DemoFixtures.sampleStdout + "\n",
                stderr: "",
                exitCode: 0,
                executionTime: 0.284,
                hostFingerprint: DemoFixtures.expectedFingerprint,
                hostTrustStatus: .demo
            )
        case .stderrWarning:
            return SSHCommandResult(
                command: command,
                stdout: DemoFixtures.sampleStdout + "\n",
                stderr: DemoFixtures.sampleStderr + "\n",
                exitCode: 0,
                executionTime: 0.342,
                hostFingerprint: DemoFixtures.expectedFingerprint,
                hostTrustStatus: .demo
            )
        case .nonZeroExit:
            return SSHCommandResult(
                command: command,
                stdout: "",
                stderr: "command exited with status 127: not found\n",
                exitCode: 127,
                executionTime: 0.091,
                hostFingerprint: DemoFixtures.expectedFingerprint,
                hostTrustStatus: .demo
            )
        case .authFailure:
            throw SSHClientError.authenticationFailed("Password rejected by \(config.host).")
        case .connectionRefused:
            throw SSHClientError.connectionFailed("Connection refused by \(config.host):\(config.port).")
        case .timeout:
            throw SSHClientError.timeout(seconds: Int(config.timeout))
        case .hostKeyMismatch:
            throw SSHClientError.hostKeyMismatch(
                host: config.host,
                port: config.port,
                expectedFingerprint: DemoFixtures.expectedFingerprint,
                receivedFingerprint: DemoFixtures.mismatchedFingerprint
            )
        case .truncated:
            return SSHCommandResult(
                command: command,
                stdout: String(repeating: "2026-12-30T10:42:00Z INFO worker healthy\n", count: 20),
                stderr: "",
                exitCode: 0,
                executionTime: 0.612,
                hostFingerprint: DemoFixtures.expectedFingerprint,
                hostTrustStatus: .demo,
                wasTruncated: true
            )
        }
    }
}

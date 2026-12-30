import Foundation

/// Outcome of a single remote SSH command execution with separated stdout and stderr streams.
public struct SSHCommandResult: Sendable, Equatable {
    public let command: String
    public let stdout: String
    public let stderr: String
    public let exitCode: Int
    public let executionTime: TimeInterval
    public let hostFingerprint: String?
    public let hostTrustStatus: HostTrustStatus?
    public let wasTruncated: Bool

    public init(
        command: String,
        stdout: String,
        stderr: String = "",
        exitCode: Int,
        executionTime: TimeInterval,
        hostFingerprint: String? = nil,
        hostTrustStatus: HostTrustStatus? = nil,
        wasTruncated: Bool = false
    ) {
        self.command = command
        self.stdout = stdout
        self.stderr = stderr
        self.exitCode = exitCode
        self.executionTime = executionTime
        self.hostFingerprint = hostFingerprint
        self.hostTrustStatus = hostTrustStatus
        self.wasTruncated = wasTruncated
    }

    /// Combined view of stdout and stderr for unified terminal display.
    public var output: String {
        OutputProcessor.combine(stdout: stdout, stderr: stderr)
    }

    public var isSuccess: Bool {
        exitCode == 0
    }

    public var hasStderr: Bool {
        !stderr.isEmpty
    }
}

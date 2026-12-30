import Foundation

/// Recorded execution history entry (never stores passwords).
public struct CommandHistoryEntry: Identifiable, Codable, Equatable, Sendable {
    public static let defaultLimit = 50

    public let id: UUID
    public let host: String
    public let port: Int
    public let username: String
    public let command: String
    public let stdout: String
    public let stderr: String
    public let exitCode: Int
    public let executionTime: TimeInterval
    public let wasTruncated: Bool
    public let timestamp: Date

    public init(
        id: UUID = UUID(),
        host: String,
        port: Int,
        username: String,
        command: String,
        stdout: String,
        stderr: String,
        exitCode: Int,
        executionTime: TimeInterval,
        wasTruncated: Bool,
        timestamp: Date = Date()
    ) {
        self.id = id
        self.host = host
        self.port = port
        self.username = username
        self.command = command
        self.stdout = stdout
        self.stderr = stderr
        self.exitCode = exitCode
        self.executionTime = executionTime
        self.wasTruncated = wasTruncated
        self.timestamp = timestamp
    }

    public var isSuccess: Bool {
        exitCode == 0
    }

    public var endpointDisplay: String {
        let bare = KnownHostEntry.stripIPv6Brackets(host)
        let hostPart = bare.contains(":") ? "[\(bare)]" : bare
        let portSuffix = port == SSHConnectionConfig.defaultPort ? "" : ":\(port)"
        return "\(username)@\(hostPart)\(portSuffix)"
    }

    /// Inserts the newest entry at the front and trims to `limit`.
    public static func appending(
        _ entry: CommandHistoryEntry,
        to entries: [CommandHistoryEntry],
        limit: Int = defaultLimit
    ) -> [CommandHistoryEntry] {
        guard limit > 0 else { return [] }
        return Array(([entry] + entries).prefix(limit))
    }
}

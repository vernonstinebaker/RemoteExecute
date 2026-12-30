import Foundation

/// Saved SSH connection metadata. Passwords are intentionally excluded and never persisted.
public struct SSHConnectionProfile: Identifiable, Codable, Equatable, Sendable {
    public let id: UUID
    public var name: String
    public var host: String
    public var port: Int
    public var username: String
    public var defaultCommand: String
    public var note: String
    public var updatedAt: Date

    public init(
        id: UUID = UUID(),
        name: String,
        host: String,
        port: Int = SSHConnectionConfig.defaultPort,
        username: String,
        defaultCommand: String = "uname -a",
        note: String = "",
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.name = name
        self.host = host
        self.port = port
        self.username = username
        self.defaultCommand = defaultCommand
        self.note = note
        self.updatedAt = updatedAt
    }

    /// Compact display string such as `deploy@app-01.example.com` or `ops@edge-01.example.net:2222`.
    public var endpointDisplay: String {
        let normalizedHost = KnownHostEntry.stripIPv6Brackets(host)
        let hostPart = normalizedHost.contains(":") ? "[\(normalizedHost)]" : normalizedHost
        let portSuffix = port == SSHConnectionConfig.defaultPort ? "" : ":\(port)"
        return "\(username)@\(hostPart)\(portSuffix)"
    }
}

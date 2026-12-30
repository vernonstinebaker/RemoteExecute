import Foundation

/// Trusted SSH host-key fingerprint recorded via Trust-On-First-Use (TOFU).
public struct KnownHostEntry: Identifiable, Codable, Equatable, Sendable {
    public let id: String
    public let host: String
    public let port: Int
    public var fingerprint: String
    public var algorithm: String
    public let firstSeenAt: Date
    public var lastSeenAt: Date

    public init(
        host: String,
        port: Int,
        fingerprint: String,
        algorithm: String,
        firstSeenAt: Date = Date(),
        lastSeenAt: Date = Date()
    ) {
        let canonical = Self.canonicalID(host: host, port: port)
        id = canonical
        self.host = Self.stripIPv6Brackets(host).lowercased()
        self.port = port
        self.fingerprint = fingerprint
        self.algorithm = algorithm
        self.firstSeenAt = firstSeenAt
        self.lastSeenAt = lastSeenAt
    }

    /// Produces a stable lowercase key, bracketing IPv6 addresses.
    public static func canonicalID(host: String, port: Int) -> String {
        let bare = stripIPv6Brackets(host.trimmingCharacters(in: .whitespacesAndNewlines)).lowercased()
        if bare.contains(":") {
            return "[\(bare)]:\(port)"
        }
        return "\(bare):\(port)"
    }

    static func stripIPv6Brackets(_ host: String) -> String {
        if host.hasPrefix("["), host.hasSuffix("]"), host.count >= 2 {
            return String(host.dropFirst().dropLast())
        }
        return host
    }
}

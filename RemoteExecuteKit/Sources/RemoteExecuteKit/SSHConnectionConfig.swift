import Foundation

/// Validated connection configuration for a single SSH command execution.
public struct SSHConnectionConfig: Sendable, Equatable {
    public static let defaultPort = 22
    public static let validPortRange = 1 ... 65535
    public static let defaultTimeout: TimeInterval = 60
    public static let timeoutRange: ClosedRange<TimeInterval> = 5 ... 600

    public let host: String
    public let port: Int
    public let username: String
    public let password: String
    public let timeout: TimeInterval

    public init(
        host: String,
        port: Int = SSHConnectionConfig.defaultPort,
        username: String,
        password: String,
        timeout: TimeInterval = SSHConnectionConfig.defaultTimeout
    ) {
        self.host = host
        self.port = port
        self.username = username
        self.password = password
        self.timeout = Self.clampedTimeout(timeout)
    }

    /// Canonical lowercase `host:port` identifier with IPv6 addresses bracketed.
    public var endpointKey: String {
        KnownHostEntry.canonicalID(host: host, port: port)
    }

    /// Validates and trims user-supplied connection fields, throwing typed `SSHClientError` values.
    public static func validated(
        host rawHost: String,
        portText rawPort: String,
        username rawUsername: String,
        password: String,
        timeout: TimeInterval = defaultTimeout
    ) throws(SSHClientError) -> SSHConnectionConfig {
        let host = try validateHost(rawHost)
        let port = try validatePort(rawPort)
        let username = rawUsername.trimmingCharacters(in: .whitespacesAndNewlines)

        guard !username.isEmpty else {
            throw .invalidCredentials("Username cannot be empty.")
        }
        guard !username.contains(where: \.isNewline) else {
            throw .invalidCredentials("Username cannot contain line breaks.")
        }
        guard !password.isEmpty else {
            throw .invalidCredentials("Password cannot be empty.")
        }

        return SSHConnectionConfig(
            host: host,
            port: port,
            username: username,
            password: password,
            timeout: clampedTimeout(timeout)
        )
    }

    /// Validates and trims a hostname or IP address literal.
    public static func validateHost(_ rawHost: String) throws(SSHClientError) -> String {
        let trimmed = rawHost.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !trimmed.hasPrefix("-") else {
            throw .invalidHost(trimmed)
        }
        let disallowedCharacters = CharacterSet.whitespacesAndNewlines
            .union(.controlCharacters)
            .union(CharacterSet(charactersIn: ";|&`$()<>\\'\"/"))
        guard trimmed.rangeOfCharacter(from: disallowedCharacters) == nil else {
            throw .invalidHost(trimmed)
        }
        return trimmed
    }

    /// Validates and parses a TCP port number in `1...65535`.
    public static func validatePort(_ rawPort: String) throws(SSHClientError) -> Int {
        let trimmed = rawPort.trimmingCharacters(in: .whitespacesAndNewlines)
        guard
            !trimmed.isEmpty,
            trimmed.allSatisfy(\.isASCII),
            trimmed.allSatisfy(\.isNumber),
            let port = Int(trimmed),
            validPortRange.contains(port) else
        {
            throw .invalidPort(trimmed)
        }
        return port
    }

    /// Validates and trims a remote command string.
    public static func validatedCommand(_ rawCommand: String) throws(SSHClientError) -> String {
        let trimmed = rawCommand.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            throw .invalidCommand
        }
        return trimmed
    }

    /// Clamps a timeout value into the supported safe range (`5...600` seconds).
    public static func clampedTimeout(_ timeout: TimeInterval) -> TimeInterval {
        guard timeout.isFinite else { return defaultTimeout }
        return min(max(timeout, timeoutRange.lowerBound), timeoutRange.upperBound)
    }
}

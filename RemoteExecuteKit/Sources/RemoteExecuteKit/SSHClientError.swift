import Foundation

/// Typed domain errors produced during validation, SSH transport, authentication, and host-key checks.
public enum SSHClientError: Error, Equatable, Sendable, LocalizedError {
    case connectionFailed(String)
    case authenticationFailed(String)
    case commandExecutionFailed(String)
    case channelCreationFailed(String)
    case hostKeyMismatch(host: String, port: Int, expectedFingerprint: String, receivedFingerprint: String)
    case timeout(seconds: Int)
    case invalidHost(String)
    case invalidPort(String)
    case invalidCredentials(String)
    case invalidCommand
    case cancelled

    public var userFacingTitle: String {
        switch self {
        case .connectionFailed: "Connection Failed"
        case .authenticationFailed: "Authentication Failed"
        case .commandExecutionFailed: "Command Failed"
        case .channelCreationFailed: "Session Channel Error"
        case .hostKeyMismatch: "Host Key Changed"
        case .timeout: "Connection Timed Out"
        case .invalidHost: "Invalid Host"
        case .invalidPort: "Invalid Port"
        case .invalidCredentials: "Invalid Credentials"
        case .invalidCommand: "Empty Command"
        case .cancelled: "Cancelled"
        }
    }

    public var errorDescription: String? {
        switch self {
        case let .connectionFailed(detail):
            "Could not connect to the remote host: \(detail)"
        case let .authenticationFailed(detail):
            "Authentication failed: \(detail)"
        case let .commandExecutionFailed(detail):
            "Command execution failed: \(detail)"
        case let .channelCreationFailed(detail):
            "Could not open an SSH session channel: \(detail)"
        case let .hostKeyMismatch(host, port, expected, received):
            "Host key mismatch for \(host):\(port). Stored \(expected), received \(received)."
        case let .timeout(seconds):
            "The SSH operation timed out after \(seconds) seconds."
        case let .invalidHost(host):
            host.isEmpty
                ? "Enter a hostname or IP address."
                : "“\(host)” is not a valid hostname or IP address."
        case let .invalidPort(port):
            port.isEmpty
                ? "Enter a port between 1 and 65535."
                : "Port “\(port)” must be a whole number between 1 and 65535."
        case let .invalidCredentials(detail):
            detail
        case .invalidCommand:
            "Enter a command to execute."
        case .cancelled:
            "The command was cancelled."
        }
    }

    public var recoverySuggestion: String? {
        switch self {
        case .connectionFailed:
            "Verify the hostname, port, and network reachability, then try again."
        case .authenticationFailed:
            "Confirm the username and password. Password authentication must be enabled on the server."
        case .commandExecutionFailed, .channelCreationFailed:
            "Check that the remote SSH server allows exec channels and try again."
        case .hostKeyMismatch:
            "Only re-trust this host if you intentionally rebuilt the server or rotated its SSH host key."
        case .timeout:
            "Increase the timeout in Settings or check whether the host is responding."
        case .invalidHost:
            "Use a hostname like app-01.example.com or an IP address without spaces."
        case .invalidPort:
            "Standard SSH uses port 22."
        case .invalidCredentials:
            "Passwords stay in memory only and are never written to disk."
        case .invalidCommand:
            "Try a quick check such as uname -a or uptime."
        case .cancelled:
            nil
        }
    }
}

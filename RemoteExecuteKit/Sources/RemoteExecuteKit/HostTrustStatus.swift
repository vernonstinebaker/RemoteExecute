import Foundation

/// Indicates how the remote server's SSH host key was verified during connection setup.
public enum HostTrustStatus: String, Codable, Equatable, Sendable {
    case trustedNewHost
    case verifiedExistingHost
    case demo

    public var label: String {
        switch self {
        case .trustedNewHost: "New host key trusted (TOFU)"
        case .verifiedExistingHost: "Host key verified"
        case .demo: "Synthetic demo fixture"
        }
    }
}

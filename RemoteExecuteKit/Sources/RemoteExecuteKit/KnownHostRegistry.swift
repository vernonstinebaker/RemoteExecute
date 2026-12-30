import Foundation

/// Outcome of verifying a server host key against the local TOFU registry.
public enum HostKeyVerificationResult: Equatable, Sendable {
    case trustedNewHost(KnownHostEntry)
    case verifiedExistingHost(KnownHostEntry)

    public var trustStatus: HostTrustStatus {
        switch self {
        case .trustedNewHost: .trustedNewHost
        case .verifiedExistingHost: .verifiedExistingHost
        }
    }

    public var entry: KnownHostEntry {
        switch self {
        case let .trustedNewHost(entry), let .verifiedExistingHost(entry):
            entry
        }
    }
}

/// Pure value-type registry enforcing Trust-On-First-Use SSH host-key verification.
public struct KnownHostRegistry: Equatable, Sendable {
    public private(set) var entries: [KnownHostEntry]

    public init(entries: [KnownHostEntry] = []) {
        self.entries = entries
    }

    public var sortedEntries: [KnownHostEntry] {
        entries.sorted { lhs, rhs in
            if lhs.lastSeenAt != rhs.lastSeenAt {
                return lhs.lastSeenAt > rhs.lastSeenAt
            }
            return lhs.id < rhs.id
        }
    }

    /// Verifies a presented host key. First-seen endpoints are trusted; mismatches throw without overwriting.
    public mutating func verify(
        host: String,
        port: Int,
        fingerprint: String,
        algorithm: String,
        at timestamp: Date = Date()
    ) throws(SSHClientError) -> HostKeyVerificationResult {
        let key = KnownHostEntry.canonicalID(host: host, port: port)
        if let index = entries.firstIndex(where: { $0.id == key }) {
            let existing = entries[index]
            guard existing.fingerprint == fingerprint else {
                throw .hostKeyMismatch(
                    host: existing.host,
                    port: existing.port,
                    expectedFingerprint: existing.fingerprint,
                    receivedFingerprint: fingerprint
                )
            }
            var updated = existing
            updated.lastSeenAt = timestamp
            updated.algorithm = algorithm
            entries[index] = updated
            return .verifiedExistingHost(updated)
        }

        let created = KnownHostEntry(
            host: host,
            port: port,
            fingerprint: fingerprint,
            algorithm: algorithm,
            firstSeenAt: timestamp,
            lastSeenAt: timestamp
        )
        entries.append(created)
        return .trustedNewHost(created)
    }

    public mutating func remove(id: String) {
        entries.removeAll { $0.id == id }
    }

    public mutating func remove(host: String, port: Int) {
        let key = KnownHostEntry.canonicalID(host: host, port: port)
        remove(id: key)
    }

    public mutating func clearAll() {
        entries.removeAll()
    }
}

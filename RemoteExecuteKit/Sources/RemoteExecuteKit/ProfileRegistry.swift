import Foundation

/// Pure value-type container for saved SSH connection profiles (never stores passwords).
public struct ProfileRegistry: Equatable, Sendable {
    public private(set) var profiles: [SSHConnectionProfile]

    public init(profiles: [SSHConnectionProfile] = []) {
        self.profiles = profiles
    }

    public var sortedProfiles: [SSHConnectionProfile] {
        profiles.sorted { lhs, rhs in
            let order = lhs.name.localizedCaseInsensitiveCompare(rhs.name)
            if order != .orderedSame {
                return order == .orderedAscending
            }
            return lhs.endpointDisplay < rhs.endpointDisplay
        }
    }

    public mutating func upsert(_ profile: SSHConnectionProfile) {
        if let index = profiles.firstIndex(where: { $0.id == profile.id }) {
            profiles[index] = profile
        } else {
            profiles.append(profile)
        }
    }

    public mutating func delete(id: UUID) {
        profiles.removeAll { $0.id == id }
    }
}

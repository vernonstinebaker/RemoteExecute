import Foundation

/// Reads fleet version metadata stamped into `Info.plist` by the `Inject Git Version` build phase.
public struct AppVersionInfo: Equatable, Sendable {
    public let shortVersion: String
    public let buildNumber: String
    public let gitCommit: String

    public init(shortVersion: String, buildNumber: String, gitCommit: String) {
        self.shortVersion = shortVersion
        self.buildNumber = buildNumber
        self.gitCommit = gitCommit
    }

    /// Formatted string shown in Settings / About, e.g. `2026.12.30 (2026123001, a25e285)`.
    public var displayString: String {
        "\(shortVersion) (\(buildNumber), \(gitCommit))"
    }

    public static func current(bundle: Bundle = .main) -> AppVersionInfo {
        from(infoDictionary: bundle.infoDictionary)
    }

    public static func from(infoDictionary: [String: Any]?) -> AppVersionInfo {
        let shortVersion = nonEmptyString(infoDictionary?["CFBundleShortVersionString"]) ?? "dev"
        let buildNumber = nonEmptyString(infoDictionary?["CFBundleVersion"]) ?? "0"
        let gitCommit = nonEmptyString(infoDictionary?["GitCommit"]) ?? "unknown"
        return AppVersionInfo(
            shortVersion: shortVersion,
            buildNumber: buildNumber,
            gitCommit: gitCommit
        )
    }

    private static func nonEmptyString(_ raw: Any?) -> String? {
        guard let value = raw as? String else { return nil }
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }
}

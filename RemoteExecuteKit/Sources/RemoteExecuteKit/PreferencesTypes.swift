import Foundation

/// Controls the overall application color scheme independently of the terminal panel.
public enum AppAppearance: String, CaseIterable, Identifiable, Codable, Sendable {
    case system
    case light
    case dark

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .system: "System"
        case .light: "Light"
        case .dark: "Dark"
        }
    }
}

/// Controls the contrast palette inside the remote output terminal surface.
public enum TerminalTheme: String, CaseIterable, Identifiable, Codable, Sendable {
    case dark
    case light

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .dark: "Dark Slate"
        case .light: "Paper Light"
        }
    }
}

/// Selects which stream is shown in the output panel when stderr is present.
public enum OutputStreamFilter: String, CaseIterable, Identifiable, Sendable {
    case combined
    case stdout
    case stderr

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .combined: "All"
        case .stdout: "stdout"
        case .stderr: "stderr"
        }
    }
}

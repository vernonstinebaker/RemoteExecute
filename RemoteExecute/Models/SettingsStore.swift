import Foundation
import Logging
import RemoteExecuteKit

/// Persisted user preferences and live session diagnostic log buffer.
@MainActor
@Observable
final class SettingsStore {
    private enum Keys {
        static let sshTimeout = "sshTimeout"
        static let verboseLogging = "verboseLogging"
        static let rememberConnection = "rememberConnection"
        static let appAppearance = "appAppearance"
        static let terminalTheme = "terminalTheme"
        static let legacyTerminalDarkTheme = "terminalDarkTheme"
        static let lastHost = "lastHost"
        static let lastPort = "lastPort"
        static let lastUser = "lastUser"
        static let lastCommand = "lastCommand"
    }

    private let defaults: UserDefaults
    private let logger = Logger(label: "plus.agility.RemoteExecute.settings")

    var sshTimeout: Double {
        didSet {
            let clamped = SSHConnectionConfig.clampedTimeout(sshTimeout)
            if clamped != sshTimeout {
                sshTimeout = clamped
                return
            }
            defaults.set(sshTimeout, forKey: Keys.sshTimeout)
        }
    }

    var verboseLogging: Bool {
        didSet {
            defaults.set(verboseLogging, forKey: Keys.verboseLogging)
            recordDiagnostic(
                level: .info,
                category: "settings",
                message: verboseLogging ? "Verbose logging enabled" : "Verbose logging disabled"
            )
        }
    }

    var rememberConnection: Bool {
        didSet {
            defaults.set(rememberConnection, forKey: Keys.rememberConnection)
            if !rememberConnection {
                lastHost = ""
                lastPort = "\(SSHConnectionConfig.defaultPort)"
                lastUser = ""
                lastCommand = ""
            }
        }
    }

    var appAppearance: AppAppearance {
        didSet {
            defaults.set(appAppearance.rawValue, forKey: Keys.appAppearance)
        }
    }

    var terminalTheme: TerminalTheme {
        didSet {
            defaults.set(terminalTheme.rawValue, forKey: Keys.terminalTheme)
        }
    }

    var lastHost: String {
        didSet { defaults.set(lastHost, forKey: Keys.lastHost) }
    }

    var lastPort: String {
        didSet { defaults.set(lastPort, forKey: Keys.lastPort) }
    }

    var lastUser: String {
        didSet { defaults.set(lastUser, forKey: Keys.lastUser) }
    }

    var lastCommand: String {
        didSet { defaults.set(lastCommand, forKey: Keys.lastCommand) }
    }

    private(set) var diagnosticBuffer = DiagnosticLogBuffer(maxEntries: 200)

    var diagnosticEntries: [DiagnosticLogEntry] {
        diagnosticBuffer.entries
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults

        let storedTimeout = defaults.object(forKey: Keys.sshTimeout) as? Double
        sshTimeout = SSHConnectionConfig.clampedTimeout(storedTimeout ?? SSHConnectionConfig.defaultTimeout)
        verboseLogging = defaults.bool(forKey: Keys.verboseLogging)
        rememberConnection = defaults.object(forKey: Keys.rememberConnection) as? Bool ?? true

        if
            let rawAppearance = defaults.string(forKey: Keys.appAppearance),
            let parsed = AppAppearance(rawValue: rawAppearance)
        {
            appAppearance = parsed
        } else {
            appAppearance = .system
        }

        if
            let rawTerminal = defaults.string(forKey: Keys.terminalTheme),
            let parsed = TerminalTheme(rawValue: rawTerminal)
        {
            terminalTheme = parsed
        } else if let legacyDark = defaults.object(forKey: Keys.legacyTerminalDarkTheme) as? Bool {
            terminalTheme = legacyDark ? .dark : .light
        } else {
            terminalTheme = .dark
        }

        lastHost = defaults.string(forKey: Keys.lastHost) ?? ""
        lastPort = defaults.string(forKey: Keys.lastPort) ?? "\(SSHConnectionConfig.defaultPort)"
        lastUser = defaults.string(forKey: Keys.lastUser) ?? ""
        lastCommand = defaults.string(forKey: Keys.lastCommand) ?? ""
    }

    func recordDiagnostic(
        level: DiagnosticLogLevel,
        category: String,
        message: String,
        timestamp: Date = Date()
    ) {
        if level == .debug, !verboseLogging {
            return
        }
        diagnosticBuffer.append(level: level, category: category, message: message, timestamp: timestamp)
        switch level {
        case .debug:
            logger.debug("[\(category)] \(message)")
        case .info:
            logger.info("[\(category)] \(message)")
        case .warning:
            logger.warning("[\(category)] \(message)")
        case .error:
            logger.error("[\(category)] \(message)")
        }
    }

    func clearDiagnostics() {
        diagnosticBuffer.clear()
    }
}

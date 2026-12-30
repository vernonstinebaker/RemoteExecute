import Foundation
import Logging
import RemoteExecuteKit

/// Top-level app container owning shared settings, SSH view model, and launch-time demo configuration.
@MainActor
@Observable
final class AppModel {
    let settings: SettingsStore
    let viewModel: SSHViewModel
    let isDemoMode: Bool
    var initialSettingsTab: SettingsSection?
    var shouldOpenSettingsOnLaunch: Bool
    var shouldOpenHistoryOnLaunch: Bool

    init(arguments: [String] = ProcessInfo.processInfo.arguments) {
        let env = ProcessInfo.processInfo.environment
        let demoEnabled = arguments.contains("--demo-fixtures") || env["REMOTEEXECUTE_DEMO"] == "1"
        isDemoMode = demoEnabled

        let settingsStore = Self.makeSettingsStore(demoEnabled: demoEnabled)
        settings = settingsStore
        if demoEnabled {
            Self.configureDemoSettings(settingsStore, arguments: arguments, environment: env)
        }

        shouldOpenSettingsOnLaunch = arguments.contains("--demo-open-settings")
        shouldOpenHistoryOnLaunch = arguments.contains("--demo-open-history")
        initialSettingsTab = Self.value(for: "--demo-settings-tab", in: arguments)
            .flatMap(SettingsSection.init(rawValue:))

        let knownHostStore = KnownHostStore(
            fileURL: demoEnabled ? nil : AtomicJSONFile.appSupportFile(named: "known_hosts.json"),
            initialEntries: demoEnabled ? DemoFixtures.knownHosts : []
        )
        let sshClient = Self.makeSSHClient(
            demoEnabled: demoEnabled,
            arguments: arguments,
            environment: env,
            knownHostStore: knownHostStore,
            settingsStore: settingsStore
        )

        let model = SSHViewModel(
            settings: settingsStore,
            sshClient: sshClient,
            knownHostStore: knownHostStore,
            profilesURL: demoEnabled ? nil : AtomicJSONFile.appSupportFile(named: "profiles.json"),
            historyURL: demoEnabled ? nil : AtomicJSONFile.appSupportFile(named: "history.json"),
            seedDemoData: demoEnabled && !arguments.contains("--demo-empty")
        )
        viewModel = model
        if demoEnabled {
            Self.applyDemoLaunchAction(to: model, arguments: arguments)
        }
    }

    private static func makeSettingsStore(demoEnabled: Bool) -> SettingsStore {
        guard demoEnabled else { return SettingsStore(defaults: .standard) }
        let suiteName = "plus.agility.RemoteExecute.demo.\(UUID().uuidString)"
        return SettingsStore(defaults: UserDefaults(suiteName: suiteName) ?? .standard)
    }

    private static func configureDemoSettings(
        _ settingsStore: SettingsStore,
        arguments: [String],
        environment: [String: String]
    ) {
        let appearanceRaw = value(for: "--demo-appearance", in: arguments) ?? environment["REMOTEEXECUTE_APPEARANCE"]
        if let appearanceRaw, let appearance = AppAppearance(rawValue: appearanceRaw) {
            settingsStore.appAppearance = appearance
        }
        let terminalRaw = value(for: "--demo-terminal", in: arguments) ?? environment["REMOTEEXECUTE_TERMINAL"]
        if let terminalRaw, let terminal = TerminalTheme(rawValue: terminalRaw) {
            settingsStore.terminalTheme = terminal
        }
        settingsStore.verboseLogging = true
        for entry in DemoFixtures.sampleDiagnosticLogs {
            settingsStore.recordDiagnostic(
                level: entry.level,
                category: entry.category,
                message: entry.message,
                timestamp: entry.timestamp
            )
        }
    }

    private static func makeSSHClient(
        demoEnabled: Bool,
        arguments: [String],
        environment: [String: String],
        knownHostStore: KnownHostStore,
        settingsStore: SettingsStore
    ) -> any SSHCommandExecuting {
        if demoEnabled {
            let rawScenario = value(for: "--demo-scenario", in: arguments) ?? environment["REMOTEEXECUTE_SCENARIO"]
            let scenario = rawScenario.flatMap(DemoSSHClient.Scenario.init(rawValue:)) ?? .stderrWarning
            let delay: Duration = arguments.contains("--demo-slow") ? .seconds(8) : .milliseconds(120)
            return DemoSSHClient(scenario: scenario, artificialDelay: delay)
        }
        return LiveSSHClient(
            knownHostStore: knownHostStore,
            logger: Logger(label: "plus.agility.RemoteExecute.ssh")
        ) { [weak settingsStore] level, message in
            Task { @MainActor in
                settingsStore?.recordDiagnostic(level: level, category: "ssh", message: message)
            }
        }
    }

    private static func applyDemoLaunchAction(to model: SSHViewModel, arguments: [String]) {
        if arguments.contains("--demo-run") {
            if model.password.isEmpty {
                model.password = "demo-pass"
            }
            model.executeCommand()
        } else if arguments.contains("--demo-mismatch") {
            model.triggerDemoHostKeyMismatch()
        } else if arguments.contains("--demo-error") {
            model.activeError = .connectionFailed("Connection refused by 198.51.100.10:22.")
        }
    }

    private static func value(for flag: String, in arguments: [String]) -> String? {
        let prefix = "\(flag)="
        if let match = arguments.first(where: { $0.hasPrefix(prefix) }) {
            return String(match.dropFirst(prefix.count))
        }
        if let index = arguments.firstIndex(of: flag), index + 1 < arguments.count {
            return arguments[index + 1]
        }
        return nil
    }
}

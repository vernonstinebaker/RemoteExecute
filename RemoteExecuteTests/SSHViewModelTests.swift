import Foundation
@testable import RemoteExecute
import RemoteExecuteKit
import Testing

@MainActor
@Suite("SSHViewModel & SettingsStore")
struct SSHViewModelTests {
    private func makeIsolatedSettings() -> (SettingsStore, String) {
        let suite = "plus.agility.RemoteExecute.tests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite) ?? .standard
        defaults.removePersistentDomain(forName: suite)
        return (SettingsStore(defaults: defaults), suite)
    }

    @Test func `SettingsStore clamps timeout, migrates legacy theme, and clears remembered host when toggled off`() {
        let (settings, suite) = makeIsolatedSettings()
        defer { UserDefaults.standard.removePersistentDomain(forName: suite) }

        settings.sshTimeout = 2
        #expect(settings.sshTimeout == 5)
        settings.sshTimeout = 999
        #expect(settings.sshTimeout == 600)

        settings.lastHost = "app-01.example.com"
        settings.lastPort = "2222"
        settings.lastUser = "deploy"
        settings.lastCommand = "uptime"
        settings.rememberConnection = false
        #expect(settings.lastHost.isEmpty)
        #expect(settings.lastPort == "22")
        #expect(settings.lastUser.isEmpty)
        #expect(settings.lastCommand.isEmpty)

        let legacySuite = "plus.agility.RemoteExecute.legacy.\(UUID().uuidString)"
        let legacyDefaults = UserDefaults(suiteName: legacySuite) ?? .standard
        defer { legacyDefaults.removePersistentDomain(forName: legacySuite) }
        legacyDefaults.set(false, forKey: "terminalDarkTheme")
        let migrated = SettingsStore(defaults: legacyDefaults)
        #expect(migrated.terminalTheme == .light)
        #expect(migrated.appAppearance == .system)
    }

    @Test func `SettingsStore filters debug logs when verboseLogging is off`() {
        let (settings, suite) = makeIsolatedSettings()
        defer { UserDefaults.standard.removePersistentDomain(forName: suite) }

        settings.recordDiagnostic(level: .debug, category: "ssh", message: "hidden debug")
        #expect(settings.diagnosticEntries.isEmpty)

        settings.verboseLogging = true
        settings.recordDiagnostic(level: .debug, category: "ssh", message: "visible debug")
        #expect(settings.diagnosticEntries.contains { $0.message == "visible debug" })
    }

    @Test func `ViewModel executes command, separates stdout/stderr, saves history, and never saves password`(
    ) async throws {
        let (settings, suite) = makeIsolatedSettings()
        defer { UserDefaults.standard.removePersistentDomain(forName: suite) }
        let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent("re-vm-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }
        let historyURL = tempDir.appendingPathComponent("history.json")
        let profilesURL = tempDir.appendingPathComponent("profiles.json")

        let vm = SSHViewModel(
            settings: settings,
            sshClient: DemoSSHClient(scenario: .stderrWarning, artificialDelay: .zero),
            profilesURL: profilesURL,
            historyURL: historyURL
        )
        vm.host = "app-01.example.com"
        vm.port = "2222"
        vm.username = "deploy"
        vm.password = "super-secret-password"
        vm.command = "uname -a"

        #expect(vm.canExecute)
        vm.executeCommand()
        try await Task.sleep(for: .milliseconds(100))

        #expect(!vm.isExecuting)
        #expect(vm.exitCode == 0)
        #expect(vm.hasStderr)
        #expect(!vm.stdout.isEmpty)
        #expect(vm.history.count == 1)
        #expect(settings.lastHost == "app-01.example.com")
        #expect(settings.lastPort == "2222")

        let savedHistory = try String(contentsOf: historyURL, encoding: .utf8)
        #expect(!savedHistory.contains("super-secret-password"))

        vm.outputFilter = .stderr
        #expect(vm.displayedOutput == vm.stderr)
        vm.outputFilter = .stdout
        #expect(vm.displayedOutput == vm.stdout)
    }

    @Test func `ViewModel surfaces inline validation errors and rejects invalid port execution`() {
        let (settings, suite) = makeIsolatedSettings()
        defer { UserDefaults.standard.removePersistentDomain(forName: suite) }
        let vm = SSHViewModel(settings: settings, sshClient: DemoSSHClient(scenario: .success, artificialDelay: .zero))

        vm.host = "bad host"
        vm.port = "99999"
        vm.password = "pw"

        #expect(vm.hostValidationError != nil)
        #expect(vm.portValidationError != nil)
        #expect(!vm.canExecute)

        vm.executeCommand()
        #expect(vm.activeError != nil)
    }

    @Test func `ViewModel routes hostKeyMismatch to dedicated sheet state and supports cancel`() async throws {
        let (settings, suite) = makeIsolatedSettings()
        defer { UserDefaults.standard.removePersistentDomain(forName: suite) }
        let vm = SSHViewModel(
            settings: settings,
            sshClient: DemoSSHClient(scenario: .hostKeyMismatch, artificialDelay: .zero)
        )
        vm.host = "app-01.example.com"
        vm.port = "22"
        vm.username = "deploy"
        vm.password = "pw"
        vm.command = "uptime"

        vm.executeCommand()
        try await Task.sleep(for: .milliseconds(100))

        #expect(vm.activeError == nil)
        guard case .hostKeyMismatch = vm.mismatchedHostError else {
            Issue.record("Expected mismatchedHostError to be populated")
            return
        }

        let slowVM = SSHViewModel(
            settings: settings,
            sshClient: DemoSSHClient(scenario: .success, artificialDelay: .seconds(5))
        )
        slowVM.password = "pw"
        slowVM.executeCommand()
        #expect(slowVM.isExecuting)
        slowVM.cancelExecution()
        #expect(!slowVM.isExecuting)
    }

    @Test func `ViewModel saves and deletes profiles and reloads history cleanly`() throws {
        let (settings, suite) = makeIsolatedSettings()
        defer { UserDefaults.standard.removePersistentDomain(forName: suite) }
        let vm = SSHViewModel(settings: settings, sshClient: DemoSSHClient(scenario: .success, artificialDelay: .zero))

        vm.host = "edge-01.example.net"
        vm.port = "2200"
        vm.username = "ops"
        vm.command = "uptime"

        let saved = try #require(vm.saveCurrentAsProfile(name: "Edge Node"))
        #expect(vm.profiles.count == 1)
        #expect(vm.selectedProfileID == saved.id)

        vm.deleteProfile(id: saved.id)
        #expect(vm.profiles.isEmpty)
        #expect(vm.selectedProfileID == nil)

        let entry = DemoFixtures.history[0]
        vm.loadHistoryEntry(entry)
        #expect(vm.host == entry.host)
        #expect(vm.exitCode == entry.exitCode)
        vm.clearOutput()
        #expect(!vm.hasOutput)
    }

    @Test func `ViewModel recovers cleanly from corrupt profiles and history JSON`() throws {
        let (settings, suite) = makeIsolatedSettings()
        defer { UserDefaults.standard.removePersistentDomain(forName: suite) }
        let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent("re-corrupt-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }
        let profilesURL = tempDir.appendingPathComponent("profiles.json")
        let historyURL = tempDir.appendingPathComponent("history.json")
        try Data("not valid json".utf8).write(to: profilesURL)
        try Data("[[broken".utf8).write(to: historyURL)

        let vm = SSHViewModel(
            settings: settings,
            sshClient: DemoSSHClient(scenario: .success, artificialDelay: .zero),
            profilesURL: profilesURL,
            historyURL: historyURL
        )
        #expect(vm.profiles.isEmpty)
        #expect(vm.history.isEmpty)
        #expect(vm.persistenceNotice != nil)
    }

    @Test func `ViewModel ignores stale task results after cancel and relaunch`() async throws {
        let (settings, suite) = makeIsolatedSettings()
        defer { UserDefaults.standard.removePersistentDomain(forName: suite) }

        let vm = SSHViewModel(
            settings: settings,
            sshClient: SequenceSSHClient()
        )
        vm.host = "app-01.example.com"
        vm.port = "22"
        vm.username = "deploy"
        vm.password = "pw"
        vm.command = "first"
        vm.executeCommand()
        vm.cancelExecution()

        vm.command = "second"
        vm.executeCommand()
        try await Task.sleep(for: .milliseconds(250))

        #expect(!vm.isExecuting)
        #expect(vm.stdout == "second-output\n")
        #expect(vm.lastExecutedCommand == "second")
    }
}

private actor SequenceSSHClient: SSHCommandExecuting {
    func executeCommand(_ command: String, config: SSHConnectionConfig) async throws -> SSHCommandResult {
        if command == "first" {
            try? await Task.sleep(for: .milliseconds(120))
            return SSHCommandResult(command: command, stdout: "stale-output\n", exitCode: 0, executionTime: 0.12)
        }
        try await Task.sleep(for: .milliseconds(30))
        return SSHCommandResult(command: command, stdout: "second-output\n", exitCode: 0, executionTime: 0.03)
    }
}

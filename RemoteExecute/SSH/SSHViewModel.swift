import Foundation
import RemoteExecuteKit

/// Main observable state container driving connection editing, command execution, history, profiles, and trust.
@MainActor
@Observable
final class SSHViewModel {
    let settings: SettingsStore
    let sshClient: any SSHCommandExecuting
    let knownHostStore: KnownHostStore
    let profilesURL: URL?
    let historyURL: URL?

    var host: String
    var port: String
    var username: String
    var password: String = "" // Kept strictly in memory; never persisted.
    var command: String
    var selectedProfileID: UUID?

    var profiles: [SSHConnectionProfile] = []
    var history: [CommandHistoryEntry] = []
    var knownHosts: [KnownHostEntry] = []
    var persistenceNotice: String?

    var isExecuting = false
    var stdout = ""
    var stderr = ""
    var exitCode: Int?
    var executionDuration: TimeInterval?
    var lastHostFingerprint: String?
    var lastHostTrustStatus: HostTrustStatus?
    var lastExecutedCommand: String?
    var wasTruncated = false
    var didCopyOutput = false

    var outputFilter: OutputStreamFilter = .combined
    var activeError: SSHClientError?
    var mismatchedHostError: SSHClientError?

    var profileRegistry = ProfileRegistry()
    var executionTask: Task<Void, Never>?
    var activeRunID: UUID?
    var copyFeedbackTask: Task<Void, Never>?

    init(
        settings: SettingsStore,
        sshClient: any SSHCommandExecuting,
        knownHostStore: KnownHostStore = KnownHostStore(),
        profilesURL: URL? = nil,
        historyURL: URL? = nil,
        seedDemoData: Bool = false
    ) {
        self.settings = settings
        self.sshClient = sshClient
        self.knownHostStore = knownHostStore
        self.profilesURL = profilesURL
        self.historyURL = historyURL

        host = settings.lastHost.isEmpty ? "app-01.example.com" : settings.lastHost
        port = settings.lastPort.isEmpty ? "\(SSHConnectionConfig.defaultPort)" : settings.lastPort
        username = settings.lastUser.isEmpty ? "deploy" : settings.lastUser
        command = settings.lastCommand.isEmpty ? "uname -a && uptime" : settings.lastCommand

        if seedDemoData {
            applyDemoSeed()
        } else {
            loadPersistedState()
            Task { await refreshKnownHosts() }
        }
    }

    var hostValidationError: String? {
        guard !host.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return nil }
        do {
            _ = try SSHConnectionConfig.validateHost(host)
            return nil
        } catch {
            return error.errorDescription
        }
    }

    var portValidationError: String? {
        guard !port.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return nil }
        do {
            _ = try SSHConnectionConfig.validatePort(port)
            return nil
        } catch {
            return error.errorDescription
        }
    }

    var canExecute: Bool {
        guard
            !isExecuting, !password.isEmpty,
            (try? SSHConnectionConfig.validateHost(host)) != nil,
            (try? SSHConnectionConfig.validatePort(port)) != nil,
            !username.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
            (try? SSHConnectionConfig.validatedCommand(command)) != nil else
        {
            return false
        }
        return true
    }

    var hasOutput: Bool { !stdout.isEmpty || !stderr.isEmpty || exitCode != nil }
    var hasStderr: Bool { !stderr.isEmpty }
    var outputByteCount: Int { displayedOutput.utf8.count }
    var outputLineCount: Int { OutputProcessor.countLines(in: displayedOutput) }

    var displayedOutput: String {
        switch outputFilter {
        case .combined: OutputProcessor.combine(stdout: stdout, stderr: stderr)
        case .stdout: stdout
        case .stderr: stderr
        }
    }

    var recentCommands: [String] {
        var seen = Set<String>()
        var result: [String] = []
        for entry in history where seen.insert(entry.command).inserted {
            result.append(entry.command)
            if result.count == 4 { break }
        }
        return result
    }
}

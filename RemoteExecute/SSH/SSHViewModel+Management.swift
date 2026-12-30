import Foundation
import RemoteExecuteKit

#if os(macOS)
    import AppKit
#elseif canImport(UIKit)
    import UIKit
#endif

extension SSHViewModel {
    func applyDemoSeed() {
        profileRegistry = ProfileRegistry(profiles: DemoFixtures.profiles)
        profiles = profileRegistry.sortedProfiles
        history = DemoFixtures.history
        knownHosts = DemoFixtures.knownHosts
        if let first = profiles.first {
            selectedProfileID = first.id
            host = first.host
            port = "\(first.port)"
            username = first.username
            command = first.defaultCommand
        }
        if let latest = history.first {
            stdout = latest.stdout
            stderr = latest.stderr
            exitCode = latest.exitCode
            executionDuration = latest.executionTime
            lastExecutedCommand = latest.command
            lastHostFingerprint = DemoFixtures.expectedFingerprint
            lastHostTrustStatus = .demo
            wasTruncated = latest.wasTruncated
        }
    }

    func selectProfile(_ profile: SSHConnectionProfile) {
        selectedProfileID = profile.id
        host = profile.host
        port = "\(profile.port)"
        username = profile.username
        if !profile.defaultCommand.isEmpty {
            command = profile.defaultCommand
        }
        activeError = nil
    }

    func saveProfile(_ profile: SSHConnectionProfile) {
        var updated = profile
        updated.updatedAt = Date()
        profileRegistry.upsert(updated)
        profiles = profileRegistry.sortedProfiles
        persistProfiles()
        settings.recordDiagnostic(level: .info, category: "profiles", message: "Saved profile \(updated.name)")
    }

    func saveCurrentAsProfile(name: String) -> SSHConnectionProfile? {
        guard
            let validHost = try? SSHConnectionConfig.validateHost(host),
            let validPort = try? SSHConnectionConfig.validatePort(port) else
        {
            return nil
        }
        let cleanUser = username.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanName.isEmpty, !cleanUser.isEmpty else { return nil }
        let profile = SSHConnectionProfile(
            name: cleanName,
            host: validHost,
            port: validPort,
            username: cleanUser,
            defaultCommand: command.trimmingCharacters(in: .whitespacesAndNewlines)
        )
        saveProfile(profile)
        selectedProfileID = profile.id
        return profile
    }

    func deleteProfile(id: UUID) {
        profileRegistry.delete(id: id)
        profiles = profileRegistry.sortedProfiles
        if selectedProfileID == id {
            selectedProfileID = nil
        }
        persistProfiles()
    }

    func loadHistoryEntry(_ entry: CommandHistoryEntry) {
        host = entry.host
        port = "\(entry.port)"
        username = entry.username
        command = entry.command
        stdout = entry.stdout
        stderr = entry.stderr
        exitCode = entry.exitCode
        executionDuration = entry.executionTime
        lastExecutedCommand = entry.command
        wasTruncated = entry.wasTruncated
        outputFilter = .combined
    }

    func deleteHistoryEntry(id: UUID) {
        history.removeAll { $0.id == id }
        persistHistory()
    }

    func clearHistory() {
        history.removeAll()
        persistHistory()
    }

    func refreshKnownHosts() async {
        knownHosts = await knownHostStore.loadEntries()
        if let loadError = await knownHostStore.lastLoadError {
            persistenceNotice = loadError
        }
    }

    func removeKnownHost(id: String) {
        Task {
            await knownHostStore.remove(id: id)
            await refreshKnownHosts()
        }
    }

    func clearAllKnownHosts() {
        Task {
            await knownHostStore.clearAll()
            await refreshKnownHosts()
        }
    }

    func forgetAndRetryMismatchedHost() {
        guard case let .hostKeyMismatch(mismatchedHost, mismatchedPort, _, _) = mismatchedHostError else {
            return
        }
        mismatchedHostError = nil
        Task {
            await knownHostStore.remove(host: mismatchedHost, port: mismatchedPort)
            await refreshKnownHosts()
            settings.recordDiagnostic(
                level: .warning,
                category: "trust",
                message: "Removed stored key for \(mismatchedHost):\(mismatchedPort) and retrying"
            )
            executeCommand()
        }
    }

    func triggerDemoHostKeyMismatch() {
        mismatchedHostError = .hostKeyMismatch(
            host: "app-01.example.com",
            port: 22,
            expectedFingerprint: DemoFixtures.expectedFingerprint,
            receivedFingerprint: DemoFixtures.mismatchedFingerprint
        )
    }

    func copyOutput() {
        let content = displayedOutput
        guard !content.isEmpty else { return }
        #if os(macOS)
            NSPasteboard.general.clearContents()
            NSPasteboard.general.setString(content, forType: .string)
        #elseif canImport(UIKit)
            UIPasteboard.general.string = content
        #endif
        didCopyOutput = true
        copyFeedbackTask?.cancel()
        copyFeedbackTask = Task {
            try? await Task.sleep(for: .seconds(1.5))
            if !Task.isCancelled {
                didCopyOutput = false
            }
        }
    }

    func loadPersistedState() {
        if let profilesURL, FileManager.default.fileExists(atPath: profilesURL.path) {
            do {
                let loaded = try AtomicJSONFile.load([SSHConnectionProfile].self, from: profilesURL)
                profileRegistry = ProfileRegistry(profiles: loaded)
                profiles = profileRegistry.sortedProfiles
            } catch {
                persistenceNotice = "Saved hosts file could not be read: \(error.localizedDescription)"
                settings.recordDiagnostic(level: .error, category: "storage", message: persistenceNotice ?? "")
            }
        }
        if let historyURL, FileManager.default.fileExists(atPath: historyURL.path) {
            do {
                history = try AtomicJSONFile.load([CommandHistoryEntry].self, from: historyURL)
            } catch {
                persistenceNotice = "History file could not be read: \(error.localizedDescription)"
                settings.recordDiagnostic(level: .error, category: "storage", message: persistenceNotice ?? "")
            }
        }
    }

    func persistProfiles() {
        guard let profilesURL else { return }
        do {
            try AtomicJSONFile.save(profileRegistry.sortedProfiles, to: profilesURL)
        } catch {
            persistenceNotice = "Could not save host profiles: \(error.localizedDescription)"
            settings.recordDiagnostic(level: .error, category: "storage", message: persistenceNotice ?? "")
        }
    }

    func persistHistory() {
        guard let historyURL else { return }
        do {
            try AtomicJSONFile.save(history, to: historyURL)
        } catch {
            persistenceNotice = "Could not save command history: \(error.localizedDescription)"
            settings.recordDiagnostic(level: .error, category: "storage", message: persistenceNotice ?? "")
        }
    }
}

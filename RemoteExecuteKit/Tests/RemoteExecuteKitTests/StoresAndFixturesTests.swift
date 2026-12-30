import Foundation
@testable import RemoteExecuteKit
import Testing

@Suite("Profiles, History & Demo Fixtures")
struct StoresAndFixturesTests {
    @Test func `ProfileStore upserts, sorts, deletes, and never encodes password fields`() throws {
        let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent("re-prof-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }
        let fileURL = tempDir.appendingPathComponent("profiles.json")

        let alpha = SSHConnectionProfile(
            name: "Edge Proxy",
            host: "edge-01.example.net",
            port: 2222,
            username: "ops",
            defaultCommand: "uptime"
        )
        let beta = SSHConnectionProfile(
            name: "App Server",
            host: "app-01.example.com",
            port: 22,
            username: "deploy",
            defaultCommand: "df -h"
        )

        var registry = ProfileRegistry()
        registry.upsert(alpha)
        registry.upsert(beta)
        #expect(registry.sortedProfiles.map(\.name) == ["App Server", "Edge Proxy"])

        try AtomicJSONFile.save(registry.profiles, to: fileURL)
        let rawJSON = try String(contentsOf: fileURL, encoding: .utf8)
        #expect(!rawJSON.lowercased().contains("password"))

        let loaded: [SSHConnectionProfile] = try AtomicJSONFile.load([SSHConnectionProfile].self, from: fileURL)
        #expect(loaded.count == 2)

        var updatedBeta = beta
        updatedBeta.port = 2200
        registry.upsert(updatedBeta)
        #expect(registry.profiles.count == 2)
        #expect(registry.profiles.first { $0.id == beta.id }?.port == 2200)

        registry.delete(id: alpha.id)
        #expect(registry.profiles.map(\.id) == [beta.id])
    }

    @Test func `CommandHistoryEntry caps history with newest first`() {
        var entries: [CommandHistoryEntry] = []
        for idx in 1 ... 5 {
            let item = CommandHistoryEntry(
                host: "app-01.example.com",
                port: 22,
                username: "ops",
                command: "echo \(idx)",
                stdout: "\(idx)\n",
                stderr: "",
                exitCode: 0,
                executionTime: 0.1,
                wasTruncated: false,
                timestamp: Date(timeIntervalSince1970: TimeInterval(1_767_000_000 + idx))
            )
            entries = CommandHistoryEntry.appending(item, to: entries, limit: 3)
        }
        #expect(entries.count == 3)
        #expect(entries.map(\.command) == ["echo 5", "echo 4", "echo 3"])
    }

    @Test func `DemoFixtures only use RFC 5737 or example domains`() {
        let forbiddenSubstrings = ["vdsmini", "vdsmacbookair", "orangepi"]
        let forbiddenPrefixes = ["192.168.", "100.", "10."]
        for profile in DemoFixtures.profiles {
            for token in forbiddenSubstrings {
                #expect(!profile.host.localizedCaseInsensitiveContains(token))
            }
            for prefix in forbiddenPrefixes {
                #expect(!profile.host.hasPrefix(prefix))
            }
            #expect(
                profile.host.hasSuffix(".example.com")
                    || profile.host.hasSuffix(".example.net")
                    || profile.host.hasPrefix("198.51.100.")
            )
        }
    }

    @Test func `DemoSSHClient supports success and error scenarios deterministically`() async throws {
        let config = try SSHConnectionConfig.validated(
            host: "app-01.example.com",
            portText: "22",
            username: "ops",
            password: "demo"
        )
        let client = DemoSSHClient(scenario: .success, artificialDelay: .zero)
        let result = try await client.executeCommand("uname -a", config: config)
        #expect(result.exitCode == 0)
        #expect(!result.stdout.isEmpty)
        #expect(result.hostTrustStatus == .demo)

        let failing = DemoSSHClient(scenario: .hostKeyMismatch, artificialDelay: .zero)
        await #expect(throws: SSHClientError.hostKeyMismatch(
            host: "app-01.example.com",
            port: 22,
            expectedFingerprint: DemoFixtures.expectedFingerprint,
            receivedFingerprint: DemoFixtures.mismatchedFingerprint
        )) {
            _ = try await failing.executeCommand("uname -a", config: config)
        }
    }

    @Test func `DiagnosticLogBuffer enforces capacity cap`() {
        var buffer = DiagnosticLogBuffer(maxEntries: 3)
        for idx in 1 ... 5 {
            buffer.append(level: .info, category: "ssh", message: "msg \(idx)")
        }
        #expect(buffer.entries.count == 3)
        #expect(buffer.entries.map(\.message) == ["msg 3", "msg 4", "msg 5"])
    }
}

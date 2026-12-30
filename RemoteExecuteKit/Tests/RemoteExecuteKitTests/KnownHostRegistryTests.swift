import Foundation
@testable import RemoteExecuteKit
import Testing

@Suite("KnownHostRegistry TOFU Verification")
struct KnownHostRegistryTests {
    private let t0 = Date(timeIntervalSince1970: 1_767_000_000)
    private let t1 = Date(timeIntervalSince1970: 1_767_000_600)

    @Test func `First unseen host is trusted and recorded`() throws {
        var registry = KnownHostRegistry()
        let result = try registry.verify(
            host: "APP-01.example.com",
            port: 22,
            fingerprint: "SHA256:abc123",
            algorithm: "ssh-ed25519",
            at: t0
        )

        guard case let .trustedNewHost(entry) = result else {
            Issue.record("Expected trustedNewHost, got \(result)")
            return
        }
        #expect(entry.id == "app-01.example.com:22")
        #expect(entry.fingerprint == "SHA256:abc123")
        #expect(entry.firstSeenAt == t0)
        #expect(entry.lastSeenAt == t0)
        #expect(registry.entries.count == 1)
    }

    @Test func `Matching host key verifies and updates lastSeenAt`() throws {
        var registry = KnownHostRegistry()
        _ = try registry.verify(
            host: "app-01.example.com",
            port: 22,
            fingerprint: "SHA256:abc123",
            algorithm: "ssh-ed25519",
            at: t0
        )
        let second = try registry.verify(
            host: "app-01.example.com",
            port: 22,
            fingerprint: "SHA256:abc123",
            algorithm: "ssh-ed25519",
            at: t1
        )

        guard case let .verifiedExistingHost(entry) = second else {
            Issue.record("Expected verifiedExistingHost, got \(second)")
            return
        }
        #expect(entry.firstSeenAt == t0)
        #expect(entry.lastSeenAt == t1)
    }

    @Test func `Mismatched host key fails loudly and does not overwrite stored key`() throws {
        var registry = KnownHostRegistry()
        _ = try registry.verify(
            host: "app-01.example.com",
            port: 22,
            fingerprint: "SHA256:expected",
            algorithm: "ssh-ed25519",
            at: t0
        )

        #expect(throws: SSHClientError.hostKeyMismatch(
            host: "app-01.example.com",
            port: 22,
            expectedFingerprint: "SHA256:expected",
            receivedFingerprint: "SHA256:tampered"
        )) {
            _ = try registry.verify(
                host: "app-01.example.com",
                port: 22,
                fingerprint: "SHA256:tampered",
                algorithm: "ssh-ed25519",
                at: t1
            )
        }
        #expect(registry.entries.first?.fingerprint == "SHA256:expected")
    }

    @Test func `Different ports are tracked independently`() throws {
        var registry = KnownHostRegistry()
        _ = try registry.verify(
            host: "app-01.example.com",
            port: 22,
            fingerprint: "SHA256:p22",
            algorithm: "ssh-ed25519",
            at: t0
        )
        _ = try registry.verify(
            host: "app-01.example.com",
            port: 2222,
            fingerprint: "SHA256:p2222",
            algorithm: "ssh-ed25519",
            at: t0
        )
        #expect(registry.entries.count == 2)
    }

    @Test func `IPv6 hosts canonicalize with brackets`() {
        #expect(KnownHostEntry.canonicalID(host: "2001:DB8::10", port: 2222) == "[2001:db8::10]:2222")
        #expect(KnownHostEntry.canonicalID(host: "[2001:DB8::10]", port: 22) == "[2001:db8::10]:22")
    }

    @Test func `Remove and clear allow re-trusting host key`() throws {
        var registry = KnownHostRegistry()
        _ = try registry.verify(
            host: "app-01.example.com",
            port: 22,
            fingerprint: "SHA256:old",
            algorithm: "ssh-ed25519",
            at: t0
        )
        registry.remove(id: "app-01.example.com:22")
        #expect(registry.entries.isEmpty)

        let retrust = try registry.verify(
            host: "app-01.example.com",
            port: 22,
            fingerprint: "SHA256:new",
            algorithm: "ssh-ed25519",
            at: t1
        )
        if case let .trustedNewHost(entry) = retrust {
            #expect(entry.fingerprint == "SHA256:new")
        } else {
            Issue.record("Expected retrust as trustedNewHost")
        }

        registry.clearAll()
        #expect(registry.entries.isEmpty)
    }

    @Test func `KnownHostStore persists atomically and recovers cleanly from corrupt JSON`() async throws {
        let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent("re-known-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }
        let fileURL = tempDir.appendingPathComponent("known_hosts.json")

        let store = KnownHostStore(fileURL: fileURL)
        _ = try await store.verify(
            host: "db-01.example.com",
            port: 22,
            fingerprint: "SHA256:dbkey",
            algorithm: "ssh-ed25519",
            at: t0
        )

        let reloaded = KnownHostStore(fileURL: fileURL)
        let entries = await reloaded.loadEntries()
        #expect(entries.count == 1)
        #expect(entries.first?.fingerprint == "SHA256:dbkey")

        try Data("{corrupt json".utf8).write(to: fileURL)
        let corruptStore = KnownHostStore(fileURL: fileURL)
        let recovered = await corruptStore.loadEntries()
        #expect(recovered.isEmpty)
        let loadError = await corruptStore.lastLoadError
        #expect(loadError != nil)
    }
}

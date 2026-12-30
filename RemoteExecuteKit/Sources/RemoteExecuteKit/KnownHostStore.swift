import Foundation

/// Thread-safe TOFU host-key store backed by an optional JSON file on disk.
public actor KnownHostStore {
    private let fileURL: URL?
    private var registry: KnownHostRegistry
    private var hasLoaded = false
    public private(set) var lastLoadError: String?

    public init(fileURL: URL? = nil, initialEntries: [KnownHostEntry] = []) {
        self.fileURL = fileURL
        registry = KnownHostRegistry(entries: initialEntries)
        hasLoaded = fileURL == nil
    }

    public func loadEntries() -> [KnownHostEntry] {
        ensureLoaded()
        return registry.sortedEntries
    }

    public func verify(
        host: String,
        port: Int,
        fingerprint: String,
        algorithm: String,
        at timestamp: Date = Date()
    ) throws -> HostKeyVerificationResult {
        ensureLoaded()
        let result = try registry.verify(
            host: host,
            port: port,
            fingerprint: fingerprint,
            algorithm: algorithm,
            at: timestamp
        )
        persistIfNeeded()
        return result
    }

    public func remove(id: String) {
        ensureLoaded()
        registry.remove(id: id)
        persistIfNeeded()
    }

    public func remove(host: String, port: Int) {
        ensureLoaded()
        registry.remove(host: host, port: port)
        persistIfNeeded()
    }

    public func clearAll() {
        ensureLoaded()
        registry.clearAll()
        persistIfNeeded()
    }

    private func ensureLoaded() {
        guard !hasLoaded else { return }
        hasLoaded = true
        guard let fileURL else { return }
        guard FileManager.default.fileExists(atPath: fileURL.path) else {
            lastLoadError = nil
            return
        }
        do {
            let decoded = try AtomicJSONFile.load([KnownHostEntry].self, from: fileURL)
            registry = KnownHostRegistry(entries: decoded)
            lastLoadError = nil
        } catch {
            registry = KnownHostRegistry()
            lastLoadError = "Could not read known hosts file: \(error.localizedDescription)"
        }
    }

    private func persistIfNeeded() {
        guard let fileURL else { return }
        do {
            try AtomicJSONFile.save(registry.sortedEntries, to: fileURL)
        } catch {
            lastLoadError = "Could not save known hosts file: \(error.localizedDescription)"
        }
    }
}

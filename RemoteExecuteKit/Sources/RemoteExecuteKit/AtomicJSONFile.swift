import Foundation

/// Atomic JSON persistence helper used by stores in `RemoteExecuteKit`.
public enum AtomicJSONFile {
    /// Loads a JSON array or object from disk. Missing files return a caller-supplied default via `loadOrDefault`.
    public static func load<T: Decodable>(_ type: T.Type, from url: URL) throws -> T {
        let data = try Data(contentsOf: url)
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try decoder.decode(type, from: data)
    }

    /// Writes encoded JSON atomically, creating parent directories when needed.
    public static func save(_ value: some Encodable, to url: URL) throws {
        let directory = url.deletingLastPathComponent()
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        let data = try encoder.encode(value)
        try data.write(to: url, options: [.atomic])
    }

    /// Returns the default Application Support directory URL for RemoteExecute persisted data.
    public static func appSupportFile(named filename: String) -> URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        return base.appendingPathComponent("RemoteExecute", isDirectory: true).appendingPathComponent(filename)
    }
}

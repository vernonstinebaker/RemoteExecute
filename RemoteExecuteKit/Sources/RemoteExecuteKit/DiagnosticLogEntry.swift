import Foundation

/// Severity level for in-app session diagnostic log entries.
public enum DiagnosticLogLevel: String, Codable, Equatable, Sendable {
    case debug
    case info
    case warning
    case error

    public var label: String {
        rawValue.uppercased()
    }
}

/// Structured session log entry surfaced in Settings -> Diagnostics.
public struct DiagnosticLogEntry: Identifiable, Equatable, Sendable {
    public let id: UUID
    public let timestamp: Date
    public let level: DiagnosticLogLevel
    public let category: String
    public let message: String

    public init(
        id: UUID = UUID(),
        timestamp: Date = Date(),
        level: DiagnosticLogLevel,
        category: String,
        message: String
    ) {
        self.id = id
        self.timestamp = timestamp
        self.level = level
        self.category = category
        self.message = message
    }
}

/// Fixed-capacity buffer preventing unbounded session diagnostic log growth.
public struct DiagnosticLogBuffer: Equatable, Sendable {
    public let maxEntries: Int
    public private(set) var entries: [DiagnosticLogEntry] = []

    public init(maxEntries: Int = 200) {
        self.maxEntries = max(1, maxEntries)
    }

    public mutating func append(
        level: DiagnosticLogLevel,
        category: String,
        message: String,
        timestamp: Date = Date()
    ) {
        entries.append(
            DiagnosticLogEntry(
                timestamp: timestamp,
                level: level,
                category: category,
                message: message
            )
        )
        if entries.count > maxEntries {
            entries.removeFirst(entries.count - maxEntries)
        }
    }

    public mutating func clear() {
        entries.removeAll()
    }
}

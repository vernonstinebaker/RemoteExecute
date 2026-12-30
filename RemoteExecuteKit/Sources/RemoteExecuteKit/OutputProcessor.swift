import Foundation

/// Decoded output stream summary produced by `BoundedOutputBuffer`.
public struct ProcessedOutput: Equatable, Sendable {
    public let text: String
    public let byteCount: Int
    public let totalReceivedBytes: Int
    public let lineCount: Int
    public let wasTruncated: Bool

    public init(
        text: String,
        byteCount: Int,
        totalReceivedBytes: Int,
        lineCount: Int,
        wasTruncated: Bool
    ) {
        self.text = text
        self.byteCount = byteCount
        self.totalReceivedBytes = totalReceivedBytes
        self.lineCount = lineCount
        self.wasTruncated = wasTruncated
    }
}

/// Accumulates stream chunks with a hard memory cap and UTF-8 scalar-safe truncation.
public struct BoundedOutputBuffer: Sendable {
    public let maxBytes: Int
    private var data = Data()
    private var totalReceivedBytes = 0
    private var wasTruncated = false

    public init(maxBytes: Int = OutputProcessor.defaultMaxBytesPerStream) {
        self.maxBytes = max(0, maxBytes)
    }

    public mutating func append(_ chunk: Data) {
        totalReceivedBytes += chunk.count
        guard data.count < maxBytes else {
            if !chunk.isEmpty {
                wasTruncated = true
            }
            return
        }
        let remaining = maxBytes - data.count
        if chunk.count <= remaining {
            data.append(chunk)
        } else {
            data.append(chunk.prefix(remaining))
            wasTruncated = true
        }
    }

    public func finalize() -> ProcessedOutput {
        let decoded = OutputProcessor.decodeUTF8PreservingScalarBoundary(data)
        return ProcessedOutput(
            text: decoded.text,
            byteCount: decoded.validByteCount,
            totalReceivedBytes: totalReceivedBytes,
            lineCount: OutputProcessor.countLines(in: decoded.text),
            wasTruncated: wasTruncated
        )
    }
}

/// Formatting and UTF-8 boundary helpers for SSH output streams.
public enum OutputProcessor {
    public static let defaultMaxBytesPerStream = 512 * 1024

    public static func combine(stdout: String, stderr: String) -> String {
        switch (stdout.isEmpty, stderr.isEmpty) {
        case (true, true):
            ""
        case (false, true):
            stdout
        case (true, false):
            stderr
        case (false, false):
            stdout.hasSuffix("\n")
                ? "\(stdout)--- stderr ---\n\(stderr)"
                : "\(stdout)\n--- stderr ---\n\(stderr)"
        }
    }

    public static func countLines(in text: String) -> Int {
        guard !text.isEmpty else { return 0 }
        let trimmed = text.hasSuffix("\n") ? text.dropLast() : Substring(text)
        return trimmed.split(separator: "\n", omittingEmptySubsequences: false).count
    }

    public static func formatDuration(_ seconds: TimeInterval) -> String {
        let clamped = max(0, seconds)
        if clamped < 1.0 {
            let milliseconds = Int((clamped * 1000).rounded())
            return "\(milliseconds) ms"
        }
        return String(format: "%.2f s", clamped)
    }

    public static func formatBytes(_ byteCount: Int) -> String {
        let clamped = max(0, byteCount)
        if clamped < 1024 {
            return "\(clamped) B"
        }
        if clamped < 1024 * 1024 {
            return String(format: "%.1f KB", Double(clamped) / 1024.0)
        }
        return String(format: "%.1f MB", Double(clamped) / 1_048_576.0)
    }

    static func decodeUTF8PreservingScalarBoundary(_ data: Data) -> (text: String, validByteCount: Int) {
        if let text = String(bytes: data, encoding: .utf8) {
            return (text, data.count)
        }
        // Trim up to 3 trailing bytes if a multi-byte UTF-8 sequence was cut at the buffer cap.
        let maxTrim = min(3, data.count)
        if maxTrim > 0 {
            for trim in 1 ... maxTrim {
                let candidate = data.dropLast(trim)
                if let text = String(bytes: candidate, encoding: .utf8) {
                    return (text, candidate.count)
                }
            }
        }
        return (decodeLossyUTF8([UInt8](data)), data.count)
    }

    private static func decodeLossyUTF8(_ bytes: [UInt8]) -> String {
        var decoder = UTF8()
        var iterator = bytes.makeIterator()
        var scalars = String.UnicodeScalarView()
        while true {
            switch decoder.decode(&iterator) {
            case let .scalarValue(scalar):
                scalars.append(scalar)
            case .emptyInput:
                return String(scalars)
            case .error:
                scalars.append("\u{FFFD}")
            }
        }
    }
}

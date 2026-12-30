import Foundation
@testable import RemoteExecuteKit
import Testing

@Suite("OutputProcessor Boundaries & Formatting")
struct OutputProcessorTests {
    @Test func `BoundedBuffer truncates on exact byte limit without splitting UTF-8 scalar`() {
        var buffer = BoundedOutputBuffer(maxBytes: 5)
        // "ab" (2 bytes) + "é" (2 bytes) + "é" (2 bytes) => 6 bytes; max 5 must keep "abé" (4 bytes), not half a scalar
        buffer.append(Data("abéé".utf8))
        let processed = buffer.finalize()
        #expect(processed.wasTruncated)
        #expect(processed.text == "abé")
        #expect(processed.byteCount == 4)
    }

    @Test func `BoundedBuffer preserves non-truncated multi-chunk output`() {
        var buffer = BoundedOutputBuffer(maxBytes: 64)
        buffer.append(Data("line 1\n".utf8))
        buffer.append(Data("line 2\n".utf8))
        let processed = buffer.finalize()
        #expect(!processed.wasTruncated)
        #expect(processed.text == "line 1\nline 2\n")
        #expect(processed.lineCount == 2)
    }

    @Test func `BoundedBuffer rejects further appends once full`() {
        var buffer = BoundedOutputBuffer(maxBytes: 4)
        buffer.append(Data("1234".utf8))
        buffer.append(Data("5678".utf8))
        let processed = buffer.finalize()
        #expect(processed.wasTruncated)
        #expect(processed.text == "1234")
        #expect(processed.totalReceivedBytes == 8)
    }

    @Test func `BoundedBuffer decodes invalid binary bytes lossily without crashing`() {
        var buffer = BoundedOutputBuffer(maxBytes: 16)
        buffer.append(Data([0xFF, 0xFE, 0x41, 0x0A, 0x80, 0x42]))
        let processed = buffer.finalize()
        #expect(!processed.wasTruncated)
        #expect(processed.text.contains("A"))
        #expect(processed.text.contains("B"))
        #expect(processed.text.contains("\u{FFFD}"))
    }

    @Test func `countLines handles empty, trailing newline, and blank lines`() {
        #expect(OutputProcessor.countLines(in: "") == 0)
        #expect(OutputProcessor.countLines(in: "single") == 1)
        #expect(OutputProcessor.countLines(in: "single\n") == 1)
        #expect(OutputProcessor.countLines(in: "a\n\nb\n") == 3)
    }

    @Test func `Combine handles stdout only, stderr only, and both cleanly`() {
        #expect(OutputProcessor.combine(stdout: "ok\n", stderr: "") == "ok\n")
        #expect(OutputProcessor.combine(stdout: "", stderr: "warn") == "warn")
        #expect(OutputProcessor.combine(stdout: "ok", stderr: "warn") == "ok\n--- stderr ---\nwarn")
        #expect(OutputProcessor.combine(stdout: "ok\n", stderr: "warn\n") == "ok\n--- stderr ---\nwarn\n")
        #expect(OutputProcessor.combine(stdout: "", stderr: "") == "")
    }

    @Test func `Duration formatting switches between ms and seconds`() {
        #expect(OutputProcessor.formatDuration(0.042) == "42 ms")
        #expect(OutputProcessor.formatDuration(1.234) == "1.23 s")
        #expect(OutputProcessor.formatDuration(0) == "0 ms")
    }

    @Test func `Byte formatting uses clean human units`() {
        #expect(OutputProcessor.formatBytes(0) == "0 B")
        #expect(OutputProcessor.formatBytes(512) == "512 B")
        #expect(OutputProcessor.formatBytes(2048) == "2.0 KB")
        #expect(OutputProcessor.formatBytes(1_048_576) == "1.0 MB")
    }

    @Test func `AppVersionInfo reads fleet metadata and falls back gracefully`() {
        let info = AppVersionInfo.from(infoDictionary: [
            "CFBundleShortVersionString": "2026.12.30",
            "CFBundleVersion": "2026123001",
            "GitCommit": "abc1234"
        ])
        #expect(info.displayString == "2026.12.30 (2026123001, abc1234)")

        let fallback = AppVersionInfo.from(infoDictionary: ["CFBundleShortVersionString": "   "])
        #expect(fallback.shortVersion == "dev")
        #expect(fallback.buildNumber == "0")
        #expect(fallback.gitCommit == "unknown")
    }
}

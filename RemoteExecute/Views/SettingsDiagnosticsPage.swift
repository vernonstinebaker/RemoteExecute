import RemoteExecuteKit
import SwiftUI

#if os(macOS)
    import AppKit
#elseif canImport(UIKit)
    import UIKit
#endif

struct SettingsDiagnosticsPage: View {
    let settings: SettingsStore
    @State private var copied = false

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            SettingsSubsection(label: "SESSION LOG") {
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text(settings.verboseLogging ? "Debug logging active" : "Info / Warning / Error only")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Spacer()
                        Button {
                            copyLogs()
                        } label: {
                            Label(copied ? "Copied" : "Copy Log", systemImage: copied ? "checkmark" : "doc.on.doc")
                        }
                        .buttonStyle(SettingsButtonStyle(isPrimary: false))
                        .disabled(settings.diagnosticEntries.isEmpty)

                        Button(role: .destructive) {
                            settings.clearDiagnostics()
                        } label: {
                            Label("Clear", systemImage: "trash")
                        }
                        .buttonStyle(SettingsButtonStyle(isPrimary: false))
                        .disabled(settings.diagnosticEntries.isEmpty)
                    }

                    if settings.diagnosticEntries.isEmpty {
                        SettingsEmptyState(
                            title: "No Diagnostic Events",
                            subtitle: "Run a command or enable Verbose Logging in General to inspect session events.",
                            systemImage: "doc.text"
                        )
                    } else {
                        VStack(alignment: .leading, spacing: 6) {
                            ForEach(settings.diagnosticEntries.reversed()) { entry in
                                DiagnosticRowView(entry: entry)
                            }
                        }
                        .padding(12)
                        .background(InputSurface(cornerRadius: 12))
                    }
                }
            }
        }
    }

    private func copyLogs() {
        let lines = settings.diagnosticEntries.map { entry in
            "[\(entry.level.label)] [\(entry.category)] \(entry.message)"
        }
        let payload = lines.joined(separator: "\n")
        #if os(macOS)
            NSPasteboard.general.clearContents()
            NSPasteboard.general.setString(payload, forType: .string)
        #elseif canImport(UIKit)
            UIPasteboard.general.string = payload
        #endif
        copied = true
        Task {
            try? await Task.sleep(for: .seconds(1.5))
            copied = false
        }
    }
}

private struct DiagnosticRowView: View {
    let entry: DiagnosticLogEntry

    private var tint: Color {
        switch entry.level {
        case .debug: .secondary
        case .info: AppTheme.accent
        case .warning: AppTheme.amber
        case .error: AppTheme.danger
        }
    }

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            TagBadge(text: entry.level.label, tint: tint)
                .frame(minWidth: 56, alignment: .center)
            VStack(alignment: .leading, spacing: 2) {
                Text(entry.message)
                    .font(.caption.monospaced())
                    .textSelection(.enabled)
                Text("\(entry.category) · \(entry.timestamp, format: .dateTime.hour().minute().second())")
                    .font(.caption2.monospacedDigit())
                    .foregroundStyle(.tertiary)
            }
            Spacer(minLength: 0)
        }
    }
}

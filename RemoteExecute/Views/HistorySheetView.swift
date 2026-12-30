import RemoteExecuteKit
import SwiftUI

struct HistorySheetView: View {
    let entries: [CommandHistoryEntry]
    let onSelect: (CommandHistoryEntry) -> Void
    let onDelete: (UUID) -> Void
    let onClearAll: () -> Void
    let onClose: () -> Void

    @State private var confirmClearAll = false

    var body: some View {
        NavigationStack {
            Group {
                if entries.isEmpty {
                    SettingsEmptyState(
                        title: "No Command History",
                        subtitle: "Commands you execute appear here for quick recall. Passwords are never saved.",
                        systemImage: "clock.arrow.circlepath"
                    )
                    .padding(24)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    List {
                        ForEach(entries) { entry in
                            Button {
                                onSelect(entry)
                            } label: {
                                HistoryRowView(entry: entry)
                            }
                            .buttonStyle(.plain)
                            .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                Button(role: .destructive) {
                                    onDelete(entry.id)
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                            }
                        }
                    }
                    #if os(macOS)
                    .listStyle(.inset)
                    #endif
                }
            }
            .navigationTitle("History")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done", action: onClose)
                }
                if !entries.isEmpty {
                    ToolbarItem(placement: .destructiveAction) {
                        Button("Clear All", role: .destructive) {
                            confirmClearAll = true
                        }
                    }
                }
            }
            .confirmationDialog(
                "Clear all command history?",
                isPresented: $confirmClearAll,
                titleVisibility: .visible
            ) {
                Button("Clear History", role: .destructive, action: onClearAll)
                Button("Cancel", role: .cancel) {}
            }
        }
        #if os(macOS)
        .frame(minWidth: 520, minHeight: 420)
        #endif
    }
}

private struct HistoryRowView: View {
    let entry: CommandHistoryEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                ExitStatusBadge(exitCode: entry.exitCode)
                Text(entry.endpointDisplay)
                    .font(.caption.monospaced())
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                Spacer()
                Text(entry.timestamp, style: .relative)
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }
            Text(entry.command)
                .font(.system(.callout, design: .monospaced))
                .foregroundStyle(.primary)
                .lineLimit(2)
            HStack(spacing: 10) {
                Text(OutputProcessor.formatDuration(entry.executionTime))
                    .font(.caption2.monospacedDigit())
                    .foregroundStyle(.secondary)
                if entry.wasTruncated {
                    TagBadge(text: "TRUNCATED", tint: AppTheme.amber)
                }
            }
        }
        .padding(.vertical, 4)
        .contentShape(Rectangle())
    }
}

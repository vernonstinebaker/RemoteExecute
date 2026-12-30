import RemoteExecuteKit
import SwiftUI

struct SettingsKnownHostsPage: View {
    let viewModel: SSHViewModel
    @State private var confirmClearAll = false

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            SettingsSubsection(label: "TRUSTED FINGERPRINTS (TOFU)") {
                VStack(alignment: .leading, spacing: 12) {
                    if viewModel.knownHosts.isEmpty {
                        SettingsEmptyState(
                            title: "No Known Hosts",
                            subtitle: "Server SHA-256 fingerprints are pinned automatically on first connection.",
                            systemImage: "checkmark.shield"
                        )
                    } else {
                        VStack(spacing: 8) {
                            ForEach(viewModel.knownHosts) { entry in
                                KnownHostRow(entry: entry) {
                                    viewModel.removeKnownHost(id: entry.id)
                                }
                            }
                        }

                        Button(role: .destructive) {
                            confirmClearAll = true
                        } label: {
                            Label("Clear All Known Hosts", systemImage: "trash")
                                .foregroundStyle(AppTheme.danger)
                        }
                        .buttonStyle(SettingsButtonStyle(isPrimary: false))
                    }
                }
            }
        }
        .task {
            await viewModel.refreshKnownHosts()
        }
        .confirmationDialog(
            "Forget all trusted SSH host keys?",
            isPresented: $confirmClearAll,
            titleVisibility: .visible
        ) {
            Button("Clear All", role: .destructive) {
                viewModel.clearAllKnownHosts()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("The next connection to each host will re-pin its current key using Trust-On-First-Use.")
        }
    }
}

private struct KnownHostRow: View {
    let entry: KnownHostEntry
    let onDelete: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "key.horizontal.fill")
                .font(.callout)
                .foregroundStyle(AppTheme.success)
                .frame(width: 28, height: 28)
                .background(RoundedRectangle(cornerRadius: 8).fill(AppTheme.success.opacity(0.12)))

            VStack(alignment: .leading, spacing: 4) {
                Text(entry.id)
                    .font(.callout.monospaced().weight(.semibold))
                    .lineLimit(1)
                    .truncationMode(.middle)
                    .textSelection(.enabled)
                Text(entry.fingerprint)
                    .font(.caption2.monospaced())
                    .foregroundStyle(.secondary)
                    .textSelection(.enabled)
                    .lineLimit(1)
                    .truncationMode(.middle)
                HStack(spacing: 8) {
                    TagBadge(text: entry.algorithm, tint: .secondary)
                    Text("Last seen \(entry.lastSeenAt, format: .dateTime.month().day().hour().minute())")
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                        .lineLimit(1)
                }
            }

            Spacer(minLength: 8)

            Button(role: .destructive, action: onDelete) {
                Image(systemName: "trash")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(AppTheme.danger)
                    .frame(width: 28, height: 28)
                    .background(Circle().fill(AppTheme.danger.opacity(0.10)))
            }
            .buttonStyle(.plain)
            .help("Forget host key")
            .accessibilityLabel("Forget host key for \(entry.id)")
        }
        .padding(12)
        .background(InputSurface(cornerRadius: 12))
    }
}

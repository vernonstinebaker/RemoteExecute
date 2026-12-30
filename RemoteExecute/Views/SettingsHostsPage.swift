import RemoteExecuteKit
import SwiftUI

struct SettingsHostsPage: View {
    let viewModel: SSHViewModel

    @State private var isAddingHost = false
    @State private var editingProfile: SSHConnectionProfile?

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            SettingsSubsection(label: "CONFIGURED HOSTS") {
                VStack(alignment: .leading, spacing: 12) {
                    if viewModel.profiles.isEmpty {
                        SettingsEmptyState(
                            title: "No Saved Hosts",
                            subtitle: "Add an SSH profile to switch hosts quickly. Passwords are never saved.",
                            systemImage: "server.rack"
                        )
                    } else {
                        VStack(spacing: 8) {
                            ForEach(viewModel.profiles) { profile in
                                HostProfileRow(
                                    profile: profile,
                                    onEdit: { editingProfile = profile },
                                    onDelete: { viewModel.deleteProfile(id: profile.id) }
                                )
                            }
                        }
                    }

                    // Labeled Add button positioned directly beneath the list per fleet macOS Settings convention.
                    Button {
                        isAddingHost = true
                    } label: {
                        Label("Add Host", systemImage: "plus")
                    }
                    .buttonStyle(SettingsButtonStyle(isPrimary: true))
                    .accessibilityIdentifier("settings.addHost")
                }
            }
        }
        .sheet(isPresented: $isAddingHost) {
            ProfileEditorSheet(
                existingProfile: nil,
                onSave: { created in
                    viewModel.saveProfile(created)
                    isAddingHost = false
                },
                onCancel: { isAddingHost = false }
            )
        }
        .sheet(item: $editingProfile) { profile in
            ProfileEditorSheet(
                existingProfile: profile,
                onSave: { updated in
                    viewModel.saveProfile(updated)
                    editingProfile = nil
                },
                onCancel: { editingProfile = nil }
            )
        }
    }
}

private struct HostProfileRow: View {
    let profile: SSHConnectionProfile
    let onEdit: () -> Void
    let onDelete: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "server.rack")
                .font(.callout.weight(.semibold))
                .foregroundStyle(AppTheme.accent)
                .frame(width: 30, height: 30)
                .background(RoundedRectangle(cornerRadius: 8).fill(AppTheme.accent.opacity(0.12)))

            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 8) {
                    Text(profile.name)
                        .font(.system(.callout, design: .rounded, weight: .semibold))
                    TagBadge(text: "PORT \(profile.port)", tint: .secondary)
                }
                Text(profile.endpointDisplay)
                    .font(.caption.monospaced())
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.middle)
                    .textSelection(.enabled)
                if !profile.defaultCommand.isEmpty {
                    Text(profile.defaultCommand)
                        .font(.caption2.monospaced())
                        .foregroundStyle(.tertiary)
                        .lineLimit(1)
                }
            }

            Spacer(minLength: 8)

            HStack(spacing: 6) {
                Button(action: onEdit) {
                    Image(systemName: "pencil")
                        .font(.caption.weight(.semibold))
                        .frame(width: 28, height: 28)
                        .background(Circle().fill(Color.primary.opacity(0.06)))
                }
                .buttonStyle(.plain)
                .help("Edit host")
                .accessibilityLabel("Edit \(profile.name)")

                Button(role: .destructive, action: onDelete) {
                    Image(systemName: "trash")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(AppTheme.danger)
                        .frame(width: 28, height: 28)
                        .background(Circle().fill(AppTheme.danger.opacity(0.10)))
                }
                .buttonStyle(.plain)
                .help("Delete host")
                .accessibilityLabel("Delete \(profile.name)")
            }
        }
        .padding(12)
        .background(InputSurface(cornerRadius: 12))
    }
}

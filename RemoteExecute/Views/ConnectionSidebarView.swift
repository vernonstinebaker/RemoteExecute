import RemoteExecuteKit
import SwiftUI

struct ConnectionSidebarView: View {
    let viewModel: SSHViewModel
    let terminalTheme: TerminalTheme
    let isDemoMode: Bool
    let showsInlineOutput: Bool
    let onSaveProfile: () -> Void
    let onOpenHistory: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                if isDemoMode {
                    DemoModeBanner()
                }

                if let notice = viewModel.persistenceNotice {
                    PersistenceNoticeBanner(message: notice)
                }

                SavedHostsStrip(
                    profiles: viewModel.profiles,
                    selectedProfileID: viewModel.selectedProfileID,
                    onSelect: { viewModel.selectProfile($0) },
                    onSaveCurrent: onSaveProfile
                )

                ConnectionFormCard(viewModel: viewModel)

                CommandComposerCard(
                    viewModel: viewModel,
                    onOpenHistory: onOpenHistory
                )

                if showsInlineOutput {
                    InlineOutputCard(
                        viewModel: viewModel,
                        terminalTheme: terminalTheme
                    )
                }
            }
            .padding(16)
        }
        .background(AppTheme.windowBackground)
        .navigationTitle("RemoteExecute")
        #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
        #endif
    }
}

private struct DemoModeBanner: View {
    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "flask.fill")
                .font(.caption.weight(.semibold))
                .foregroundStyle(AppTheme.accent)
            Text("Synthetic demo mode — no live SSH")
                .font(.caption.weight(.medium))
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.85)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background {
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(AppTheme.accent.opacity(0.10))
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .strokeBorder(AppTheme.accent.opacity(0.24), lineWidth: 1)
                )
        }
    }
}

private struct PersistenceNoticeBanner: View {
    let message: String

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(AppTheme.amber)
            Text(message)
                .font(.caption)
                .foregroundStyle(.primary)
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(AppTheme.amber.opacity(0.12))
        }
    }
}

private struct SavedHostsStrip: View {
    let profiles: [SSHConnectionProfile]
    let selectedProfileID: UUID?
    let onSelect: (SSHConnectionProfile) -> Void
    let onSaveCurrent: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("SAVED HOSTS")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(.tertiary)
                    .tracking(0.6)
                Spacer()
                Button(action: onSaveCurrent) {
                    Label("Save", systemImage: "plus.circle")
                        .font(.caption.weight(.medium))
                }
                .buttonStyle(.plain)
                .foregroundStyle(AppTheme.accent)
                .accessibilityLabel("Save current connection as host profile")
            }

            if profiles.isEmpty {
                Text("Save a host to jump between servers without retyping.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding(.vertical, 4)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(profiles) { profile in
                            SavedHostChip(
                                name: profile.name,
                                endpoint: profile.endpointDisplay,
                                isSelected: selectedProfileID == profile.id,
                                action: { onSelect(profile) }
                            )
                        }
                    }
                }
            }
        }
    }
}

private struct SavedHostChip: View {
    let name: String
    let endpoint: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 2) {
                Text(name)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(isSelected ? AppTheme.accent : .primary)
                    .lineLimit(1)
                Text(endpoint)
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .background {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(isSelected ? AppTheme.accent.opacity(0.14) : Color.primary.opacity(0.05))
                    .overlay(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .strokeBorder(
                                isSelected ? AppTheme.accent.opacity(0.45) : Color.primary.opacity(0.08),
                                lineWidth: 1
                            )
                    )
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(name), \(endpoint)")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

private struct ConnectionFormCard: View {
    @Bindable var viewModel: SSHViewModel
    @State private var revealPassword = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Connection", systemImage: "network")
                .font(.subheadline.weight(.semibold))

            HStack(alignment: .top, spacing: 10) {
                LabeledField(label: "Host", error: viewModel.hostValidationError) {
                    TextField("app-01.example.com", text: $viewModel.host)
                        .textFieldStyle(.plain)
                        .font(.system(.callout, design: .monospaced))
                        .disableAutocorrection(true)
                    #if os(iOS)
                        .textInputAutocapitalization(.never)
                        .keyboardType(.URL)
                    #endif
                        .accessibilityLabel("SSH Hostname or IP")
                        .accessibilityIdentifier("field.host")
                        .padding(.horizontal, 10)
                        .padding(.vertical, 8)
                        .background(InputSurface(cornerRadius: 9))
                }

                LabeledField(label: "Port", error: viewModel.portValidationError) {
                    TextField("22", text: $viewModel.port)
                        .textFieldStyle(.plain)
                        .font(.system(.callout, design: .monospaced))
                        .monospacedDigit()
                    #if os(iOS)
                        .keyboardType(.numberPad)
                    #endif
                        .accessibilityLabel("SSH Port")
                        .accessibilityIdentifier("field.port")
                        .padding(.horizontal, 10)
                        .padding(.vertical, 8)
                        .background(InputSurface(cornerRadius: 9))
                }
                .frame(width: 78)
            }

            LabeledField(label: "Username", error: nil) {
                TextField("deploy", text: $viewModel.username)
                    .textFieldStyle(.plain)
                    .font(.system(.callout, design: .monospaced))
                    .disableAutocorrection(true)
                #if os(iOS)
                    .textInputAutocapitalization(.never)
                #endif
                    .accessibilityLabel("SSH Username")
                    .accessibilityIdentifier("field.username")
                    .padding(.horizontal, 10)
                    .padding(.vertical, 8)
                    .background(InputSurface(cornerRadius: 9))
            }

            LabeledField(label: "Password", error: nil) {
                HStack(spacing: 8) {
                    Group {
                        if revealPassword {
                            TextField("Password", text: $viewModel.password)
                        } else {
                            SecureField("Password", text: $viewModel.password)
                        }
                    }
                    .textFieldStyle(.plain)
                    .font(.callout)
                    .disableAutocorrection(true)
                    #if os(iOS)
                        .textInputAutocapitalization(.never)
                    #endif
                        .accessibilityLabel("SSH Password")
                        .accessibilityIdentifier("field.password")

                    Button {
                        revealPassword.toggle()
                    } label: {
                        Image(systemName: revealPassword ? "eye.slash" : "eye")
                            .font(.caption.weight(.medium))
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(revealPassword ? "Hide password" : "Show password")
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
                .background(InputSurface(cornerRadius: 9))
            }

            HStack(spacing: 5) {
                Image(systemName: "lock.shield")
                    .font(.caption2)
                Text("Passwords stay in memory only — never written to disk.")
                    .font(.caption2)
            }
            .foregroundStyle(.secondary)
        }
        .padding(14)
        .background(GlassSurface(cornerRadius: 14))
    }
}

private struct LabeledField<Content: View>: View {
    let label: String
    let error: String?
    @ViewBuilder let content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(label)
                .font(.caption.weight(.medium))
                .foregroundStyle(.secondary)
                .lineLimit(1)
            content()
            if let error {
                Text(error)
                    .font(.caption2)
                    .foregroundStyle(AppTheme.danger)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

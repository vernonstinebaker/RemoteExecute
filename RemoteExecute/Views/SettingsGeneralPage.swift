import RemoteExecuteKit
import SwiftUI

struct SettingsGeneralPage: View {
    @Bindable var settings: SettingsStore
    let viewModel: SSHViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 22) {
            SettingsSubsection(label: "EXECUTION") {
                VStack(alignment: .leading, spacing: 14) {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Connection Timeout")
                                .font(.callout.weight(.medium))
                            Text("Applies to TCP connect, SSH handshake, and command execution.")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Stepper(value: $settings.sshTimeout, in: SSHConnectionConfig.timeoutRange, step: 5) {
                            Text("\(Int(settings.sshTimeout)) s")
                                .font(.callout.monospacedDigit())
                                .frame(minWidth: 44, alignment: .trailing)
                        }
                    }

                    Divider()

                    Toggle(isOn: $settings.verboseLogging) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Verbose Logging")
                                .font(.callout.weight(.medium))
                            Text("Captures debug-level SSH handshake and trust events in Diagnostics.")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                .padding(16)
                .background(GlassSurface(cornerRadius: 14))
            }

            SettingsSubsection(label: "APPEARANCE") {
                VStack(alignment: .leading, spacing: 14) {
                    HStack {
                        Text("App Appearance")
                            .font(.callout.weight(.medium))
                        Spacer()
                        Picker("App Appearance", selection: $settings.appAppearance) {
                            ForEach(AppAppearance.allCases) { appearance in
                                Text(appearance.title).tag(appearance)
                            }
                        }
                        .pickerStyle(.segmented)
                        .labelsHidden()
                        .frame(maxWidth: 240)
                    }

                    Divider()

                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Terminal Palette")
                                .font(.callout.weight(.medium))
                            Text("Styled independently from the rest of the interface.")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Picker("Terminal Palette", selection: $settings.terminalTheme) {
                            ForEach(TerminalTheme.allCases) { theme in
                                Text(theme.title).tag(theme)
                            }
                        }
                        .pickerStyle(.segmented)
                        .labelsHidden()
                        .frame(maxWidth: 220)
                    }
                }
                .padding(16)
                .background(GlassSurface(cornerRadius: 14))
            }

            SettingsSubsection(label: "PERSISTENCE") {
                VStack(alignment: .leading, spacing: 12) {
                    Toggle(isOn: $settings.rememberConnection) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Remember Last Connection")
                                .font(.callout.weight(.medium))
                            Text("Restores host, port, username, and command on relaunch. Never saves passwords.")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }

                    if settings.rememberConnection {
                        Divider()
                        HStack {
                            Text("Last Host")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Spacer()
                            Text(
                                settings.lastHost
                                    .isEmpty ? "None yet" :
                                    "\(settings.lastUser)@\(settings.lastHost):\(settings.lastPort)"
                            )
                            .font(.caption.monospaced())
                            .foregroundStyle(.primary)
                            .textSelection(.enabled)
                        }
                    }

                    Divider()

                    HStack {
                        Text("Command History")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Spacer()
                        Text("\(viewModel.history.count) saved")
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(16)
                .background(GlassSurface(cornerRadius: 14))
            }
        }
    }
}

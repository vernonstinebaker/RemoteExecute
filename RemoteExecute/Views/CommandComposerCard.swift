import RemoteExecuteKit
import SwiftUI

struct CommandComposerCard: View {
    @Bindable var viewModel: SSHViewModel
    let onOpenHistory: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("Command", systemImage: "terminal")
                    .font(.subheadline.weight(.semibold))
                Spacer()
                if !viewModel.history.isEmpty {
                    Button(action: onOpenHistory) {
                        Label("History", systemImage: "clock")
                            .font(.caption.weight(.medium))
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(.secondary)
                }
            }

            TextField("uname -a && uptime", text: $viewModel.command, axis: .vertical)
                .textFieldStyle(.plain)
                .font(.system(.callout, design: .monospaced))
                .lineLimit(2 ... 5)
                .disableAutocorrection(true)
            #if os(iOS)
                .textInputAutocapitalization(.never)
            #endif
                .accessibilityLabel("Remote command to execute")
                .accessibilityIdentifier("field.command")
                .padding(10)
                .background(InputSurface(cornerRadius: 9))

            if !viewModel.recentCommands.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(viewModel.recentCommands, id: \.self) { recent in
                            Button {
                                viewModel.command = recent
                            } label: {
                                Text(recent)
                                    .font(.system(size: 10, design: .monospaced))
                                    .foregroundStyle(.secondary)
                                    .lineLimit(1)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(Capsule().fill(Color.primary.opacity(0.06)))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }

            HStack(spacing: 10) {
                if viewModel.isExecuting {
                    Button(role: .destructive) {
                        viewModel.cancelExecution()
                    } label: {
                        Label("Stop", systemImage: "stop.fill")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(SettingsButtonStyle(isPrimary: false))
                    .accessibilityIdentifier("button.stop")
                } else {
                    Button {
                        viewModel.executeCommand()
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "play.fill")
                                .font(.caption.weight(.bold))
                            Text("Execute Command")
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(SettingsButtonStyle(isPrimary: true))
                    .disabled(!viewModel.canExecute)
                    .opacity(viewModel.canExecute ? 1 : 0.5)
                    .accessibilityIdentifier("button.execute")
                }
            }
            .animation(reduceMotion ? nil : .easeOut(duration: 0.16), value: viewModel.isExecuting)

            if !viewModel.isExecuting, viewModel.password.isEmpty {
                Text("Enter the SSH password to enable execution.")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(14)
        .background(GlassSurface(cornerRadius: 14))
    }
}

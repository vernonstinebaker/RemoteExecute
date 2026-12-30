import RemoteExecuteKit
import SwiftUI

struct OutputInspectorView: View {
    let viewModel: SSHViewModel
    let terminalTheme: TerminalTheme
    let isDemoMode: Bool

    var body: some View {
        VStack(spacing: 0) {
            if viewModel.hasOutput || viewModel.isExecuting {
                OutputStatusHeader(
                    viewModel: viewModel,
                    terminalTheme: terminalTheme,
                    isDemoMode: isDemoMode
                )
            }

            OutputTerminalBody(
                viewModel: viewModel,
                terminalTheme: terminalTheme,
                minHeight: 240,
                expandsToFill: true
            )
        }
        .background(AppTheme.terminalBackground(for: terminalTheme))
        .navigationTitle("Output")
        #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
        #endif
    }
}

struct InlineOutputCard: View {
    let viewModel: SSHViewModel
    let terminalTheme: TerminalTheme

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 8) {
                Label("Output", systemImage: "terminal.fill")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(AppTheme.terminalStdout(for: terminalTheme))

                Spacer()

                if let exitCode = viewModel.exitCode {
                    ExitStatusBadge(exitCode: exitCode)
                }

                if let duration = viewModel.executionDuration {
                    Text(OutputProcessor.formatDuration(duration))
                        .font(.caption2.monospacedDigit())
                        .foregroundStyle(AppTheme.terminalMuted(for: terminalTheme))
                }

                if viewModel.hasOutput {
                    Button {
                        viewModel.copyOutput()
                    } label: {
                        Image(systemName: viewModel.didCopyOutput ? "checkmark" : "doc.on.doc")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(AppTheme.terminalMuted(for: terminalTheme))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(viewModel.didCopyOutput ? "Copied output" : "Copy output")
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(AppTheme.terminalChrome(for: terminalTheme))

            if viewModel.hasStderr {
                HStack(spacing: 8) {
                    StreamFilterBar(viewModel: viewModel, terminalTheme: terminalTheme)
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 12)
                .padding(.top, 8)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(AppTheme.terminalBackground(for: terminalTheme))
            }

            OutputTerminalBody(
                viewModel: viewModel,
                terminalTheme: terminalTheme,
                minHeight: 150,
                expandsToFill: false
            )
        }
        .background(AppTheme.terminalBackground(for: terminalTheme))
        .clipShape(.rect(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.14), lineWidth: 1)
        )
    }
}

private struct OutputStatusHeader: View {
    let viewModel: SSHViewModel
    let terminalTheme: TerminalTheme
    let isDemoMode: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                if let exitCode = viewModel.exitCode {
                    ExitStatusBadge(exitCode: exitCode)
                } else if viewModel.isExecuting {
                    TagBadge(text: "RUNNING", tint: AppTheme.accentBright)
                }

                if let duration = viewModel.executionDuration {
                    Label(OutputProcessor.formatDuration(duration), systemImage: "timer")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(AppTheme.terminalMuted(for: terminalTheme))
                }

                if viewModel.hasOutput {
                    Text(
                        "\(viewModel.outputLineCount) lines · \(OutputProcessor.formatBytes(viewModel.outputByteCount))"
                    )
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(AppTheme.terminalMuted(for: terminalTheme))
                }

                Spacer(minLength: 0)

                if let trust = viewModel.lastHostTrustStatus {
                    TrustStatusPill(status: trust, isDemoMode: isDemoMode)
                }
            }

            if let command = viewModel.lastExecutedCommand, !command.isEmpty {
                HStack(spacing: 6) {
                    Text("$")
                        .foregroundStyle(AppTheme.accentBright)
                    Text(command)
                        .foregroundStyle(AppTheme.terminalStdout(for: terminalTheme))
                        .lineLimit(2)
                        .textSelection(.enabled)
                }
                .font(.system(.caption, design: .monospaced))
            }

            if viewModel.hasStderr || viewModel.wasTruncated {
                HStack(spacing: 12) {
                    if viewModel.hasStderr {
                        StreamFilterBar(viewModel: viewModel, terminalTheme: terminalTheme)
                    }
                    Spacer()
                    if viewModel.wasTruncated {
                        Label("Output truncated at 512 KB per stream", systemImage: "scissors")
                            .font(.caption2.weight(.medium))
                            .foregroundStyle(AppTheme.amber)
                    }
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(AppTheme.terminalChrome(for: terminalTheme))
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(Color.primary.opacity(0.12))
                .frame(height: 1)
        }
    }
}

private struct StreamFilterBar: View {
    @Bindable var viewModel: SSHViewModel
    let terminalTheme: TerminalTheme

    var body: some View {
        Picker("Output stream", selection: $viewModel.outputFilter) {
            ForEach(OutputStreamFilter.allCases) { filter in
                Text(filter.title).tag(filter)
            }
        }
        .pickerStyle(.segmented)
        .labelsHidden()
        .frame(maxWidth: 230)
        .colorScheme(terminalTheme == .dark ? .dark : .light)
    }
}

private struct OutputTerminalBody: View {
    let viewModel: SSHViewModel
    let terminalTheme: TerminalTheme
    let minHeight: CGFloat
    let expandsToFill: Bool

    var body: some View {
        Group {
            if viewModel.isExecuting, !viewModel.hasOutput {
                VStack(spacing: 12) {
                    ProgressView()
                        .tint(AppTheme.accentBright)
                    Text("Connecting over SSH and running command…")
                        .font(.callout)
                        .foregroundStyle(AppTheme.terminalMuted(for: terminalTheme))
                    if expandsToFill {
                        Button("Stop") {
                            viewModel.cancelExecution()
                        }
                        .buttonStyle(.bordered)
                        .tint(AppTheme.amber)
                    }
                }
                .frame(maxWidth: .infinity, minHeight: minHeight, maxHeight: expandsToFill ? .infinity : nil)
                .padding()
            } else if viewModel.hasOutput {
                ScrollView([.vertical, .horizontal]) {
                    renderedOutputText
                        .font(.system(.footnote, design: .monospaced))
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                        .padding(14)
                }
                .defaultScrollAnchor(.topLeading)
                .frame(
                    maxWidth: .infinity,
                    minHeight: minHeight,
                    maxHeight: expandsToFill ? .infinity : 320,
                    alignment: .topLeading
                )
            } else {
                VStack(spacing: 12) {
                    Image(systemName: "terminal")
                        .font(.system(size: 32, weight: .light))
                        .foregroundStyle(AppTheme.accent.opacity(0.75))
                    Text("Ready for remote execution")
                        .font(.headline)
                        .foregroundStyle(AppTheme.terminalStdout(for: terminalTheme))
                    Text(
                        "Configure an SSH host, enter your password, and run a command " +
                            "to inspect stdout, stderr, exit status, and host trust here."
                    )
                    .font(.callout)
                    .foregroundStyle(AppTheme.terminalMuted(for: terminalTheme))
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: 360)
                    #if os(macOS)
                        HStack(spacing: 10) {
                            ShortcutHint(keys: "⌘R", label: "Run")
                            ShortcutHint(keys: "⌘K", label: "Clear")
                            ShortcutHint(keys: "⌘,", label: "Settings")
                        }
                        .padding(.top, 4)
                    #endif
                }
                .frame(maxWidth: .infinity, minHeight: minHeight, maxHeight: expandsToFill ? .infinity : nil)
                .padding(24)
            }
        }
        .background(AppTheme.terminalBackground(for: terminalTheme))
    }

    @ViewBuilder
    private var renderedOutputText: some View {
        let displayed = viewModel.displayedOutput
        if displayed.isEmpty {
            Text("(no output)")
                .foregroundStyle(AppTheme.terminalMuted(for: terminalTheme))
                .italic()
        } else if viewModel.outputFilter == .stderr {
            Text(displayed)
                .foregroundStyle(AppTheme.terminalStderr(for: terminalTheme))
        } else if viewModel.outputFilter == .stdout {
            Text(displayed)
                .foregroundStyle(AppTheme.terminalStdout(for: terminalTheme))
        } else {
            VStack(alignment: .leading, spacing: 10) {
                if !viewModel.stdout.isEmpty {
                    Text(viewModel.stdout)
                        .foregroundStyle(AppTheme.terminalStdout(for: terminalTheme))
                }
                if !viewModel.stderr.isEmpty {
                    VStack(alignment: .leading, spacing: 4) {
                        TagBadge(text: "STDERR", tint: AppTheme.terminalStderr(for: terminalTheme))
                        Text(viewModel.stderr)
                            .foregroundStyle(AppTheme.terminalStderr(for: terminalTheme))
                    }
                }
            }
        }
    }
}

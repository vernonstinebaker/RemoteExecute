import RemoteExecuteKit
import SwiftUI

struct ContentView: View {
    let appModel: AppModel

    @State private var showingSettings = false
    @State private var showingHistory = false
    @State private var showingSaveProfile = false
    @State private var editingProfile: SSHConnectionProfile?

    var body: some View {
        let vm = appModel.viewModel
        let settings = appModel.settings

        AdaptiveWorkspaceView(
            viewModel: vm,
            terminalTheme: settings.terminalTheme,
            isDemoMode: appModel.isDemoMode,
            onOpenSettings: { showingSettings = true },
            onOpenHistory: { showingHistory = true },
            onSaveProfile: { showingSaveProfile = true }
        )
        .tint(AppTheme.accent)
        .sheet(isPresented: $showingSettings) {
            SettingsView(
                settings: settings,
                viewModel: vm,
                initialSection: appModel.initialSettingsTab ?? .general,
                autoPushInitialSection: appModel.initialSettingsTab != nil,
                onClose: { showingSettings = false }
            )
        }
        .sheet(isPresented: $showingHistory) {
            HistorySheetView(
                entries: vm.history,
                onSelect: { entry in
                    vm.loadHistoryEntry(entry)
                    showingHistory = false
                },
                onDelete: { vm.deleteHistoryEntry(id: $0) },
                onClearAll: { vm.clearHistory() },
                onClose: { showingHistory = false }
            )
        }
        .sheet(item: $editingProfile) { profile in
            ProfileEditorSheet(
                existingProfile: profile,
                onSave: { updated in
                    vm.saveProfile(updated)
                    vm.selectedProfileID = updated.id
                    editingProfile = nil
                },
                onCancel: { editingProfile = nil }
            )
        }
        .sheet(isPresented: $showingSaveProfile) {
            ProfileEditorSheet(
                existingProfile: nil,
                prefillHost: vm.host,
                prefillPort: Int(vm.port) ?? SSHConnectionConfig.defaultPort,
                prefillUsername: vm.username,
                prefillCommand: vm.command,
                onSave: { created in
                    vm.saveProfile(created)
                    vm.selectedProfileID = created.id
                    showingSaveProfile = false
                },
                onCancel: { showingSaveProfile = false }
            )
        }
        .sheet(item: mismatchedHostBinding(viewModel: vm)) { mismatch in
            HostKeyMismatchView(
                host: mismatch.host,
                port: mismatch.port,
                expectedFingerprint: mismatch.expectedFingerprint,
                receivedFingerprint: mismatch.receivedFingerprint,
                onCancel: { vm.mismatchedHostError = nil },
                onTrustNewKey: { vm.forgetAndRetryMismatchedHost() }
            )
        }
        .alert(
            vm.activeError?.userFacingTitle ?? "Error",
            isPresented: errorAlertBinding(viewModel: vm),
            presenting: vm.activeError
        ) { _ in
            Button("OK", role: .cancel) { vm.activeError = nil }
        } message: { error in
            let suggestion = error.recoverySuggestion.map { "\n\($0)" } ?? ""
            Text("\(error.errorDescription ?? "An unexpected error occurred.")\(suggestion)")
        }
        .task {
            if appModel.shouldOpenSettingsOnLaunch {
                showingSettings = true
            } else if appModel.shouldOpenHistoryOnLaunch {
                showingHistory = true
            }
        }
    }

    private func errorAlertBinding(viewModel: SSHViewModel) -> Binding<Bool> {
        Binding(
            get: { viewModel.activeError != nil },
            set: { isPresented in
                if !isPresented { viewModel.activeError = nil }
            }
        )
    }

    private func mismatchedHostBinding(viewModel: SSHViewModel) -> Binding<HostKeyMismatchContext?> {
        Binding(
            get: {
                guard case let .hostKeyMismatch(host, port, expected, received) = viewModel.mismatchedHostError else {
                    return nil
                }
                return HostKeyMismatchContext(
                    host: host,
                    port: port,
                    expectedFingerprint: expected,
                    receivedFingerprint: received
                )
            },
            set: { value in
                if value == nil { viewModel.mismatchedHostError = nil }
            }
        )
    }
}

private struct HostKeyMismatchContext: Identifiable {
    let host: String
    let port: Int
    let expectedFingerprint: String
    let receivedFingerprint: String

    var id: String { "\(host):\(port):\(receivedFingerprint)" }
}

private struct AdaptiveWorkspaceView: View {
    let viewModel: SSHViewModel
    let terminalTheme: TerminalTheme
    let isDemoMode: Bool
    let onOpenSettings: () -> Void
    let onOpenHistory: () -> Void
    let onSaveProfile: () -> Void

    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    var body: some View {
        #if os(macOS)
            SplitWorkspaceView(
                viewModel: viewModel,
                terminalTheme: terminalTheme,
                isDemoMode: isDemoMode,
                onOpenSettings: onOpenSettings,
                onOpenHistory: onOpenHistory,
                onSaveProfile: onSaveProfile
            )
            .frame(minWidth: 780, minHeight: 540)
        #else
            if horizontalSizeClass == .compact {
                NavigationStack {
                    ConnectionSidebarView(
                        viewModel: viewModel,
                        terminalTheme: terminalTheme,
                        isDemoMode: isDemoMode,
                        showsInlineOutput: true,
                        onSaveProfile: onSaveProfile,
                        onOpenHistory: onOpenHistory
                    )
                    .toolbar {
                        ToolbarItem(placement: .topBarLeading) {
                            Button(action: onOpenHistory) {
                                Label("History", systemImage: "clock.arrow.circlepath")
                            }
                            .accessibilityIdentifier("toolbar.history")
                        }
                        ToolbarItem(placement: .topBarTrailing) {
                            Button(action: onOpenSettings) {
                                Label("Settings", systemImage: "gearshape")
                            }
                            .accessibilityIdentifier("toolbar.settings")
                        }
                    }
                }
            } else {
                SplitWorkspaceView(
                    viewModel: viewModel,
                    terminalTheme: terminalTheme,
                    isDemoMode: isDemoMode,
                    onOpenSettings: onOpenSettings,
                    onOpenHistory: onOpenHistory,
                    onSaveProfile: onSaveProfile
                )
            }
        #endif
    }
}

private struct SplitWorkspaceView: View {
    let viewModel: SSHViewModel
    let terminalTheme: TerminalTheme
    let isDemoMode: Bool
    let onOpenSettings: () -> Void
    let onOpenHistory: () -> Void
    let onSaveProfile: () -> Void

    var body: some View {
        NavigationSplitView {
            ConnectionSidebarView(
                viewModel: viewModel,
                terminalTheme: terminalTheme,
                isDemoMode: isDemoMode,
                showsInlineOutput: false,
                onSaveProfile: onSaveProfile,
                onOpenHistory: onOpenHistory
            )
            .navigationSplitViewColumnWidth(min: 310, ideal: 350, max: 430)
            #if os(iOS)
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button(action: onOpenSettings) {
                            Label("Settings", systemImage: "gearshape")
                        }
                        .accessibilityIdentifier("toolbar.settings")
                    }
                }
            #endif
        } detail: {
            OutputInspectorView(
                viewModel: viewModel,
                terminalTheme: terminalTheme,
                isDemoMode: isDemoMode
            )
            .toolbar {
                ToolbarItemGroup(placement: .automatic) {
                    Button(action: onOpenHistory) {
                        Label("History", systemImage: "clock.arrow.circlepath")
                    }
                    .help("Recent command history")

                    if viewModel.hasOutput {
                        Button {
                            viewModel.copyOutput()
                        } label: {
                            Label(
                                viewModel.didCopyOutput ? "Copied" : "Copy Output",
                                systemImage: viewModel.didCopyOutput ? "checkmark" : "doc.on.doc"
                            )
                        }
                        .help("Copy output (⌘⇧C)")

                        Button {
                            viewModel.clearOutput()
                        } label: {
                            Label("Clear", systemImage: "trash")
                        }
                        .help("Clear output (⌘K)")
                    }
                }
            }
        }
    }
}

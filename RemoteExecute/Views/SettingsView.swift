import RemoteExecuteKit
import SwiftUI

enum SettingsSection: String, CaseIterable, Identifiable {
    case general
    case hosts
    case knownHosts
    case diagnostics
    case about

    var id: String { rawValue }

    var title: String {
        switch self {
        case .general: "General"
        case .hosts: "Hosts"
        case .knownHosts: "Known Hosts"
        case .diagnostics: "Diagnostics"
        case .about: "About"
        }
    }

    var systemImage: String {
        switch self {
        case .general: "slider.horizontal.3"
        case .hosts: "server.rack"
        case .knownHosts: "checkmark.shield"
        case .diagnostics: "doc.text.magnifyingglass"
        case .about: "info.circle"
        }
    }

    var subtitle: String {
        switch self {
        case .general: "Timeouts, appearance, terminal contrast, and logging."
        case .hosts: "Saved SSH connection profiles (passwords are never stored)."
        case .knownHosts: "Trust-On-First-Use SSH host-key fingerprints."
        case .diagnostics: "Live session diagnostics controlled by Verbose Logging."
        case .about: "Version, build metadata, and security guarantees."
        }
    }
}

struct SettingsView: View {
    let settings: SettingsStore
    let viewModel: SSHViewModel
    var onClose: (() -> Void)?

    @State private var selection: SettingsSection
    @State private var iosPath: [SettingsSection]
    @Namespace private var sidebarSelection

    init(
        settings: SettingsStore,
        viewModel: SSHViewModel,
        initialSection: SettingsSection = .general,
        autoPushInitialSection: Bool = false,
        onClose: (() -> Void)? = nil
    ) {
        self.settings = settings
        self.viewModel = viewModel
        self.onClose = onClose
        _selection = State(initialValue: initialSection)
        _iosPath = State(initialValue: autoPushInitialSection ? [initialSection] : [])
    }

    var body: some View {
        #if os(macOS)
            HStack(spacing: 0) {
                macSidebar
                Rectangle()
                    .fill(Color.primary.opacity(0.08))
                    .frame(width: 1)
                    .ignoresSafeArea(edges: .top)
                macContentArea
            }
            .frame(minWidth: 780, minHeight: 540)
            .background(AppTheme.windowBackground)
        #else
            NavigationStack(path: $iosPath) {
                List {
                    Section {
                        ForEach(SettingsSection.allCases) { section in
                            NavigationLink(value: section) {
                                Label {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(section.title)
                                            .font(.body)
                                        Text(section.subtitle)
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                            .lineLimit(2)
                                    }
                                } icon: {
                                    Image(systemName: section.systemImage)
                                        .foregroundStyle(AppTheme.accent)
                                }
                                .padding(.vertical, 2)
                            }
                        }
                    } footer: {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("RemoteExecute \(AppVersionInfo.current().displayString)")
                                .font(.caption.monospacedDigit())
                            Text("Passwords stay in memory only. Host keys use SHA-256 TOFU verification.")
                                .font(.caption2)
                        }
                        .padding(.top, 8)
                    }
                }
                .navigationTitle("Settings")
                .navigationDestination(for: SettingsSection.self) { section in
                    iosDestination(for: section)
                }
                .toolbar {
                    if let onClose {
                        ToolbarItem(placement: .confirmationAction) {
                            Button("Done", action: onClose)
                        }
                    }
                }
            }
        #endif
    }

    #if os(macOS)
        private var macSidebar: some View {
            VStack(alignment: .leading, spacing: 0) {
                Text("Settings")
                    .font(.system(.headline, design: .rounded, weight: .bold))
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 8)
                    .padding(.bottom, 14)

                VStack(spacing: 3) {
                    ForEach(SettingsSection.allCases) { section in
                        SettingsSidebarItem(
                            section: section,
                            isSelected: selection == section,
                            namespace: sidebarSelection
                        ) {
                            withAnimation(.easeOut(duration: 0.18)) {
                                selection = section
                            }
                        }
                    }
                }

                Spacer(minLength: 0)

                Text(AppVersionInfo.current().displayString)
                    .font(.caption2.monospacedDigit())
                    .foregroundStyle(.tertiary)
                    .padding(.horizontal, 8)
            }
            .padding(.top, 20)
            .padding(.bottom, 16)
            .padding(.horizontal, 12)
            .frame(width: 210)
            .background(AppTheme.windowBackground)
        }

        private var macContentArea: some View {
            VStack(alignment: .leading, spacing: 0) {
                SettingsHeader(title: selection.title, description: selection.subtitle)

                ScrollView {
                    Group {
                        switch selection {
                        case .general:
                            SettingsGeneralPage(settings: settings, viewModel: viewModel)
                        case .hosts:
                            SettingsHostsPage(viewModel: viewModel)
                        case .knownHosts:
                            SettingsKnownHostsPage(viewModel: viewModel)
                        case .diagnostics:
                            SettingsDiagnosticsPage(settings: settings)
                        case .about:
                            SettingsAboutPage(settings: settings)
                        }
                    }
                    .padding(.horizontal, 24)
                    .padding(.top, 20)
                    .padding(.bottom, 24)
                    .frame(maxWidth: .infinity, alignment: .topLeading)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(AppTheme.windowBackground)
        }
    #else
        private func iosDestination(for section: SettingsSection) -> some View {
            ScrollView {
                Group {
                    switch section {
                    case .general:
                        SettingsGeneralPage(settings: settings, viewModel: viewModel)
                    case .hosts:
                        SettingsHostsPage(viewModel: viewModel)
                    case .knownHosts:
                        SettingsKnownHostsPage(viewModel: viewModel)
                    case .diagnostics:
                        SettingsDiagnosticsPage(settings: settings)
                    case .about:
                        SettingsAboutPage(settings: settings)
                    }
                }
                .padding(16)
            }
            .background(AppTheme.windowBackground)
            .navigationTitle(section.title)
            .navigationBarTitleDisplayMode(.inline)
        }
    #endif
}

private struct SettingsSidebarItem: View {
    let section: SettingsSection
    let isSelected: Bool
    let namespace: Namespace.ID
    let action: () -> Void

    @State private var isHovering = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Image(systemName: section.systemImage)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(isSelected ? AppTheme.accent : .secondary)
                    .frame(width: 24)
                Text(section.title)
                    .font(.system(size: 13, weight: isSelected ? .semibold : .regular, design: .rounded))
                    .foregroundStyle(isSelected ? .primary : .secondary)
                Spacer()
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 9)
            .background {
                ZStack {
                    if isSelected {
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(AppTheme.accent.opacity(0.13))
                            .matchedGeometryEffect(id: "settings_selection", in: namespace)
                    } else if isHovering {
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(Color.primary.opacity(0.05))
                    }
                }
            }
            .contentShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            isHovering = hovering
        }
    }
}

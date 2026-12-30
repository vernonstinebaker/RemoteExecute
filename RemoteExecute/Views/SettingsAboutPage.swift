import RemoteExecuteKit
import SwiftUI

#if os(macOS)
    import AppKit
#endif

struct SettingsAboutPage: View {
    let settings: SettingsStore
    private let version = AppVersionInfo.current()

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack(spacing: 16) {
                AboutAppIconView()

                VStack(alignment: .leading, spacing: 4) {
                    Text("RemoteExecute")
                        .font(.system(.title2, design: .rounded, weight: .bold))
                    Text("Native Swift SSH remote-command client for macOS, iOS, and iPadOS.")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                    Text(version.displayString)
                        .font(.caption.monospaced().monospacedDigit())
                        .foregroundStyle(.tertiary)
                        .textSelection(.enabled)
                }
            }
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(GlassSurface(cornerRadius: 16))

            SettingsSubsection(label: "BUILD METADATA") {
                VStack(spacing: 10) {
                    MetadataRow(label: "Version", value: version.shortVersion)
                    Divider()
                    MetadataRow(label: "Build", value: version.buildNumber)
                    Divider()
                    MetadataRow(label: "Git Commit", value: version.gitCommit)
                    Divider()
                    MetadataRow(label: "Timeout", value: "\(Int(settings.sshTimeout)) s")
                }
                .padding(16)
                .background(GlassSurface(cornerRadius: 14))
            }

            SettingsSubsection(label: "SECURITY & PRIVACY") {
                VStack(alignment: .leading, spacing: 8) {
                    Label(
                        "Passwords are held in memory only and never written to UserDefaults or JSON.",
                        systemImage: "lock.fill"
                    )
                    Label(
                        "Host keys use SHA-256 Trust-On-First-Use (TOFU); unexpected changes block execution.",
                        systemImage: "checkmark.shield.fill"
                    )
                    Label("MIT License — provided as-is, without warranty.", systemImage: "doc.text")
                }
                .font(.caption)
                .foregroundStyle(.secondary)
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(GlassSurface(cornerRadius: 14))
            }
        }
    }
}

private struct AboutAppIconView: View {
    var body: some View {
        #if os(macOS)
            Image(nsImage: NSApp.applicationIconImage)
                .resizable()
                .scaledToFit()
                .frame(width: 64, height: 64)
                .accessibilityHidden(true)
        #else
            Image("AboutAppIcon")
                .resizable()
                .scaledToFit()
                .frame(width: 64, height: 64)
                .clipShape(.rect(cornerRadius: 15, style: .continuous))
                .accessibilityHidden(true)
        #endif
    }
}

private struct MetadataRow: View {
    let label: String
    let value: String

    var body: some View {
        HStack {
            Text(label)
                .font(.callout)
                .foregroundStyle(.secondary)
            Spacer()
            Text(value)
                .font(.callout.monospaced().monospacedDigit())
                .textSelection(.enabled)
        }
    }
}

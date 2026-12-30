import RemoteExecuteKit
import SwiftUI

struct ExitStatusBadge: View {
    let exitCode: Int

    private var tint: Color {
        exitCode == 0 ? AppTheme.success : AppTheme.danger
    }

    var body: some View {
        HStack(spacing: 5) {
            Circle()
                .fill(tint)
                .frame(width: 6, height: 6)
            Text("Exit \(exitCode)")
                .font(.caption.weight(.semibold).monospacedDigit())
        }
        .foregroundStyle(tint)
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(Capsule().fill(tint.opacity(0.16)))
        .accessibilityLabel("Exit status \(exitCode)")
    }
}

struct TrustStatusPill: View {
    let status: HostTrustStatus
    let isDemoMode: Bool

    private var tint: Color {
        switch status {
        case .verifiedExistingHost: AppTheme.success
        case .trustedNewHost: AppTheme.amber
        case .demo: AppTheme.accentBright
        }
    }

    private var icon: String {
        switch status {
        case .verifiedExistingHost: "checkmark.shield.fill"
        case .trustedNewHost: "shield.lefthalf.filled"
        case .demo: "flask.fill"
        }
    }

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: icon)
                .font(.caption2)
            Text(isDemoMode ? "Demo Fixture" : status.label)
                .font(.caption2.weight(.medium))
        }
        .foregroundStyle(tint)
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(Capsule().fill(tint.opacity(0.14)))
    }
}

struct ShortcutHint: View {
    let keys: String
    let label: String

    var body: some View {
        HStack(spacing: 4) {
            Text(keys)
                .font(.caption2.weight(.semibold).monospaced())
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(RoundedRectangle(cornerRadius: 5).fill(Color.white.opacity(0.08)))
            Text(label)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .foregroundStyle(AppTheme.darkTerminalMuted)
    }
}

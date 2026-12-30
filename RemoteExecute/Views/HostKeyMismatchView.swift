import SwiftUI

struct HostKeyMismatchView: View {
    let host: String
    let port: Int
    let expectedFingerprint: String
    let receivedFingerprint: String
    let onCancel: () -> Void
    let onTrustNewKey: () -> Void

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 18) {
                HStack(spacing: 12) {
                    Image(systemName: "exclamationmark.shield.fill")
                        .font(.system(size: 36))
                        .foregroundStyle(AppTheme.danger)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Remote Host Key Changed")
                            .font(.title3.weight(.semibold))
                        Text("\(host):\(port)")
                            .font(.callout.monospaced())
                            .foregroundStyle(.secondary)
                    }
                }

                Text(
                    "The SSH server presented a different public key than the one previously trusted. " +
                        "This can happen after a server rebuild or key rotation — or it could indicate interception."
                )
                .font(.callout)
                .foregroundStyle(.secondary)

                VStack(alignment: .leading, spacing: 12) {
                    FingerprintComparisonRow(
                        label: "STORED FINGERPRINT",
                        fingerprint: expectedFingerprint,
                        tint: .secondary
                    )
                    FingerprintComparisonRow(
                        label: "RECEIVED FINGERPRINT",
                        fingerprint: receivedFingerprint,
                        tint: AppTheme.danger
                    )
                }
                .padding(14)
                .background(InputSurface(cornerRadius: 12))

                Spacer(minLength: 0)

                HStack(spacing: 12) {
                    Button("Cancel", role: .cancel, action: onCancel)
                        .buttonStyle(SettingsButtonStyle(isPrimary: false))
                    Spacer()
                    Button("Trust New Key & Retry", role: .destructive, action: onTrustNewKey)
                        .buttonStyle(SettingsButtonStyle(isPrimary: true))
                }
            }
            .padding(24)
            .navigationTitle("Security Warning")
            #if os(iOS)
                .navigationBarTitleDisplayMode(.inline)
            #endif
        }
        #if os(macOS)
        .frame(minWidth: 480, minHeight: 340)
        #endif
    }
}

private struct FingerprintComparisonRow: View {
    let label: String
    let fingerprint: String
    let tint: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(tint)
                .tracking(0.55)
            Text(fingerprint)
                .font(.system(.caption, design: .monospaced))
                .lineLimit(1)
                .minimumScaleFactor(0.68)
                .textSelection(.enabled)
                .foregroundStyle(.primary)
        }
    }
}

import RemoteExecuteKit
import SwiftUI

/// Visual tokens matched to the RemoteExecute slate-cyan-amber app icon.
enum AppTheme {
    static let accent = Color(red: 0.08, green: 0.62, blue: 0.68)
    static let accentBright = Color(red: 0.18, green: 0.83, blue: 0.75)
    static let amber = Color(red: 0.90, green: 0.56, blue: 0.13)
    static let danger = Color(red: 0.87, green: 0.27, blue: 0.27)
    static let success = Color(red: 0.14, green: 0.69, blue: 0.45)

    static let darkTerminalBg = Color(red: 0.055, green: 0.082, blue: 0.118)
    static let darkTerminalChrome = Color(red: 0.082, green: 0.125, blue: 0.176)
    static let darkTerminalStdout = Color(red: 0.85, green: 0.94, blue: 0.95)
    static let darkTerminalStderr = Color(red: 0.99, green: 0.74, blue: 0.34)
    static let darkTerminalMuted = Color(red: 0.52, green: 0.64, blue: 0.72)

    static let lightTerminalBg = Color(red: 0.957, green: 0.969, blue: 0.980)
    static let lightTerminalChrome = Color(red: 0.902, green: 0.925, blue: 0.949)
    static let lightTerminalStdout = Color(red: 0.075, green: 0.118, blue: 0.165)
    static let lightTerminalStderr = Color(red: 0.68, green: 0.18, blue: 0.16)
    static let lightTerminalMuted = Color(red: 0.35, green: 0.43, blue: 0.50)

    static func terminalBackground(for theme: TerminalTheme) -> Color {
        theme == .dark ? darkTerminalBg : lightTerminalBg
    }

    static func terminalChrome(for theme: TerminalTheme) -> Color {
        theme == .dark ? darkTerminalChrome : lightTerminalChrome
    }

    static func terminalStdout(for theme: TerminalTheme) -> Color {
        theme == .dark ? darkTerminalStdout : lightTerminalStdout
    }

    static func terminalStderr(for theme: TerminalTheme) -> Color {
        theme == .dark ? darkTerminalStderr : lightTerminalStderr
    }

    static func terminalMuted(for theme: TerminalTheme) -> Color {
        theme == .dark ? darkTerminalMuted : lightTerminalMuted
    }

    static var windowBackground: Color {
        #if os(macOS)
            Color(nsColor: .windowBackgroundColor)
        #else
            Color(uiColor: .systemGroupedBackground)
        #endif
    }
}

// MARK: - Shared Surfaces & Settings Components (LLMChat / LLMServerPlus style)

struct GlassSurface: View {
    let cornerRadius: CGFloat
    var emphasis = false

    init(cornerRadius: CGFloat = 14, emphasis: Bool = false) {
        self.cornerRadius = cornerRadius
        self.emphasis = emphasis
    }

    var body: some View {
        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
            .fill(emphasis ? AnyShapeStyle(.regularMaterial) : AnyShapeStyle(.thinMaterial))
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.08), lineWidth: 1)
            )
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(Color.primary.opacity(0.07), lineWidth: 0.75)
            )
            .shadow(color: .black.opacity(0.06), radius: 8, y: 2)
    }
}

struct InputSurface: View {
    let cornerRadius: CGFloat

    init(cornerRadius: CGFloat = 12) {
        self.cornerRadius = cornerRadius
    }

    var body: some View {
        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
            .fill(.thinMaterial)
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(Color.primary.opacity(0.09), lineWidth: 1)
            )
    }
}

struct SettingsHeader<Trailing: View>: View {
    let title: String
    let description: String
    let trailing: Trailing

    init(
        title: String,
        description: String,
        @ViewBuilder trailing: () -> Trailing = { EmptyView() }
    ) {
        self.title = title
        self.description = description
        self.trailing = trailing()
    }

    var body: some View {
        HStack(alignment: .top, spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.system(.title2, design: .rounded, weight: .semibold))
                if !description.isEmpty {
                    Text(description)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer(minLength: 0)
            trailing
        }
        .padding(.horizontal, 22)
        .padding(.vertical, 18)
        .background {
            Rectangle()
                .fill(AppTheme.windowBackground)
                .overlay(alignment: .bottom) {
                    Rectangle()
                        .fill(Color.primary.opacity(0.08))
                        .frame(height: 1)
                }
        }
    }
}

struct SettingsSubsection<Content: View>: View {
    let label: String
    @ViewBuilder let content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 7) {
                Capsule()
                    .fill(AppTheme.accent)
                    .frame(width: 4, height: 14)
                Text(label)
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(.tertiary)
                    .tracking(0.55)
            }
            content()
                .padding(.leading, 11)
        }
    }
}

struct SettingsEmptyState: View {
    let title: String
    let subtitle: String
    let systemImage: String

    var body: some View {
        ContentUnavailableView {
            Label(title, systemImage: systemImage)
        } description: {
            Text(subtitle)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 18)
        .background {
            InputSurface(cornerRadius: 14)
        }
    }
}

struct TagBadge: View {
    let text: String
    var tint: Color = .secondary

    var body: some View {
        Text(text)
            .font(.system(size: 10, weight: .bold))
            .foregroundStyle(tint)
            .tracking(0.45)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background {
                Capsule()
                    .fill(tint.opacity(0.12))
            }
    }
}

struct SettingsButtonStyle: ButtonStyle {
    let isPrimary: Bool
    @Environment(\.isEnabled) private var isEnabled

    init(isPrimary: Bool = false) {
        self.isPrimary = isPrimary
    }

    func makeBody(configuration: Configuration) -> some View {
        let showPrimaryFill = isPrimary && isEnabled
        configuration.label
            .font(.subheadline.weight(.medium))
            .foregroundStyle(
                showPrimaryFill
                    ? AnyShapeStyle(Color.white)
                    : AnyShapeStyle(isEnabled ? .primary : .secondary)
            )
            .padding(.horizontal, 14)
            .padding(.vertical, 9)
            .background {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(
                        showPrimaryFill
                            ? AnyShapeStyle(AppTheme.accent.gradient)
                            : isEnabled
                            ? AnyShapeStyle(.thinMaterial)
                            : AnyShapeStyle(Color.primary.opacity(0.06))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .strokeBorder(
                                showPrimaryFill ? AppTheme.accent.opacity(0.2) : Color.primary.opacity(0.09),
                                lineWidth: 1
                            )
                    )
            }
            .opacity(configuration.isPressed ? 0.84 : 1)
            .scaleEffect(configuration.isPressed ? 0.985 : 1)
            .animation(.snappy(duration: 0.16), value: configuration.isPressed)
    }
}

# RemoteExecute — Issues & QA Log

## Pre-existing issues found during Phase 0 / Code Audit

- [FIXED] **I-01 (High — Security):** Replaced `AcceptAllServerAuthDelegate` with SHA-256 TOFU verification via `KnownHostStore` with mismatch hard-fail and explicit user recovery sheet.
- [FIXED] **I-02 (High — Correctness):** Enforced `SSHConnectionConfig.timeout` across connect + handshake + exec via task group deadline throwing `SSHClientError.timeout(seconds:)`.
- [FIXED] **I-03 (High — Reliability / Concurrency):** Kept `NIOSSHHandler` and `ExecChannelHandler` on their `EventLoop` via `syncOperations.addHandler`; propagated cancellation through `ChannelBox`.
- [FIXED] **I-04 (High — Concurrency):** Migrated project to `SWIFT_VERSION = 6.0` with explicit `@MainActor` isolation; zero `#ActorIsolatedCall` warnings.
- [FIXED] **I-05 (Medium — Safety / Memory):** Separated `stdout` and `stderr` via `BoundedOutputBuffer` (`512 KB/stream`, UTF-8 scalar-safe truncation, `wasTruncated` banner).
- [FIXED] **I-06 (Medium — Validation & Error Handling):** Added typed `SSHConnectionConfig` validation (`1...65535`, host hygiene, non-empty credentials/command) and exhaustive `SSHClientError` descriptions/recovery hints.
- [FIXED] **I-07 (Medium — Dead Control):** Wired `SettingsStore.verboseLogging` to `Logger` and a live session Diagnostics viewer in Settings.
- [FIXED] **I-08 (Medium — UI Layout Bug):** Replaced fixed 80pt trailing labels with stacked labels so field labels never wrap.
- [FIXED] **I-09 (Medium — UI Layout Bug):** Routed inline output explicitly via `showsInlineOutput` (true only on iPhone compact `NavigationStack`, false on iPad/macOS `NavigationSplitView`).
- [FIXED] **I-10 (Medium — Fleet Compliance):** Added `Config/Signing.xcconfig`, symlinked `Config/Local.xcconfig`, `Config/Local.xcconfig.example`, removed committed `DEVELOPMENT_TEAM`, wired conditional `Inject Git Version` phase + About version display, added `.swiftlint.yml`, `.swiftformat`, `Makefile`, `RemoteExecuteKit` + `RemoteExecuteTests`, and custom vector `AppIcon`.
- [FIXED] **I-11 (Low — Soft-Deprecated APIs):** Replaced `NavigationView`, `.foregroundColor`, `.cornerRadius`, `RoundedBorderTextFieldStyle()`, Combine `NotificationCenter.publisher`, and `ObservableObject` with modern SwiftUI + `@Observable`.
- [FIXED] **I-12 (Low — UX / Appearance):** Decoupled `AppAppearance` (`system`/`light`/`dark`) from `TerminalTheme` (`dark`/`light`).

## QA Round 1 Findings (2026-12-30)

- [FIXED] **I-13 (High — Visual Bug):** `InlineOutputCard` stream-filter row only painted `.background(terminalBackground)` over the 230pt picker width, leaving a bright white rectangle on the trailing edge in Light mode. Fixed by spanning the container row full-width and adding the terminal background directly onto `InlineOutputCard`.
- [FIXED] **I-14 (Medium — Contrast / Accessibility):** Disabled `"Execute Command"` primary button used white text at 50% opacity on pale teal in Light mode. Updated `SettingsButtonStyle` to render disabled controls using muted surface fill + `.secondary` foreground.
- [FIXED] **I-15 (Low — Density):** Command composer text field used `lineLimit(2 ... 5)`, adding excess vertical height for single-line commands on iPhone. Tightened to `lineLimit(1 ... 5)`.
- [FIXED] **I-16 (Low — Visual Craft):** About page rendered a generic `terminal.fill` SF Symbol instead of the real compiled custom app icon. Wired `NSApp.applicationIconImage` (macOS) and `AboutAppIcon.imageset` (iOS/iPadOS).

## QA Round 2 Findings (2026-12-30)

- [FIXED] **I-17 (High — Layout Bug):** On iPad split view, terminal output was vertically centered in the detail pane leaving empty void above the text. Added `.frame(..., alignment: .topLeading)` and `.defaultScrollAnchor(.topLeading)` to the terminal `ScrollView`.
- [FIXED] **I-18 (Medium — Readability / Clipping):** `uname -a` and `uptime` lines slightly clipped at the right edge of iPad split-view detail pane. Adjusted terminal font from `.callout` to `.footnote` monospaced (still Dynamic Type aware) for comfortable 80-column visibility.
- [FIXED] **I-19 (Medium — Typography):** SHA-256 fingerprints in `HostKeyMismatchView` wrapped a single orphan character (`b`, `8`) onto a second line on iPhone. Added `.lineLimit(1).minimumScaleFactor(0.68)`.
- [FIXED] **I-20 (Medium — Data Consistency):** Demo fixture `profiles[0].defaultCommand` (`uname -a && uptime`) differed from `history[0].command` (`uname -a && uptime && df -h`). Aligned both strings.
- [FIXED] **I-21 (Low — Compact Info Density):** Added execution duration (`342 ms`) next to `Exit 0` inside iPhone `InlineOutputCard` header.
- [FIXED] **I-22 (Low — Settings Scannability):** Added concise section subtitles and a fleet-version footer (`RemoteExecute YYYY.M.D (YYYYMMDDNN, commit)`) to iOS Settings root list.

## QA Round 3 Findings (2026-12-30)

- [FIXED] **I-23 (High — Typography):** `SettingsKnownHostsPage` wrapped `app-01.example.-com:22` and `db-01.example.com :2222` awkwardly beside the algorithm badge. Moved the algorithm badge to the metadata row so hostnames sit cleanly on a single middle-truncated line.
- [FIXED] **I-24 (Medium — Fixture Freshness):** Hardcoded 2025 Unix timestamps in `DemoFixtures.history` rendered `"1 yr"` in `HistorySheetView`. Switched to relative recent timestamps (`3 min`, `30 min`, `1.5 hr`).
- [FIXED] **I-25 (Low — Destructive Styling):** `"Clear All Known Hosts"` button did not visually indicate destructive red tint inside `SettingsButtonStyle`. Applied `AppTheme.danger` foreground styling.
- [FIXED] **I-26 (Low — Compact Banner Wrap):** Demo mode banner wrapped onto two lines inside the narrow iPad split-view sidebar. Shortened copy to `"Synthetic demo mode — no live SSH"` with single-line fit.
- [NOTE] **I-27 (Tooling — Staging Version Stamp):** Remote rsync excluded `.git`, causing Simulator About screen in Round 3 to display `unknown` commit hash. Round 4 includes `.git` read-only metadata in `/tmp/remoteexecute-qa` so the real commit hash renders in About screenshots.

## QA Round 4 Findings (2026-12-30)

- [FIXED] **I-28 (Low — Visual Alignment):** In `SettingsDiagnosticsPage`, `DEBUG` and `INFO` badges had slightly different widths, offsetting log message text columns. Gave the badge `minWidth: 56` so messages align cleanly.
- [FIXED] **I-29 (Low — Redundant Control):** Compact iPhone running state displayed two `Stop` buttons (composer + inline output card). Restricted the inline output `Stop` button to `expandsToFill` (iPad/macOS detail pane).
- [FIXED] **I-30 (Low — Feedback Consistency):** `Copy Log` feedback in `SettingsDiagnosticsPage` stayed stuck on `"Copied"`; added a 1.5s auto-reset matching `SSHViewModel.copyOutput()`.

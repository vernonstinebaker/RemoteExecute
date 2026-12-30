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

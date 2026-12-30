# RemoteExecute — Decisions Log

## 2026-12-30

### D1: Foundation-only `RemoteExecuteKit` local SwiftPM package
- **Decision:** Extract core models, validation, typed error mapping, TOFU known-hosts registry & persistence, saved connection profiles, command history, output truncation/metrics, version metadata, preferences enums, and synthetic demo fixtures into a local `RemoteExecuteKit` SwiftPM library with zero SwiftUI/UIKit/AppKit/NIOSSH imports.
- **Rationale:** Matches fleet architecture (`LLMChatKit`, `StationhouseKit`), guarantees instant `swift test` execution without compiling `swift-nio-ssh`, and provides a clean `SSHCommandExecuting` seam for unit testing `SSHViewModel` offline.

### D2: Explicit `@MainActor` + Swift 6 strict concurrency (drop implicit MainActor default)
- **Decision:** Set `SWIFT_VERSION = 6.0` and drop `SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor` in favor of explicit `@MainActor` on view models/stores and `nonisolated` on `LiveSSHClient` and NIOSSH handlers/delegates.
- **Rationale:** Eliminates the baseline `#ActorIsolatedCall` warning cleanly and ensures `NIOSSHHandler` stays strictly confined to its `EventLoop`, resolving the Swift 6 `Sendable` error.

### D3: Trust-On-First-Use (TOFU) host key verification
- **Decision:** Replace `AcceptAllServerAuthDelegate` with a SHA-256 TOFU verifier backed by `KnownHostStore`. First connections to an unseen `host:port` record the fingerprint and surface a clear amber trust banner in the UI; subsequent mismatches hard-fail with `SSHClientError.hostKeyMismatch` until the user explicitly removes or replaces the entry in Settings → Known Hosts (or via the mismatch recovery sheet).
- **Rationale:** Dramatically safer than silently accepting any host key while remaining frictionless for ad-hoc SSH connections; completely testable offline against synthetic fingerprints.

### D4: Passwords remain strictly in memory
- **Decision:** Connection profiles (`SSHConnectionProfile`), `SettingsStore`, and `CommandHistoryEntry` never persist passwords. Passwords stay in `SSHViewModel` memory only, stated clearly in the UI.
- **Rationale:** Preserves the original app's security invariant without introducing unrequested Keychain entitlement churn; matches the README honesty bar.

### D5: Independent App Appearance & Terminal Theme
- **Decision:** Decouple `AppAppearance` (`system` / `light` / `dark`, defaulting to `system`) from `TerminalTheme` (`dark` / `light`, defaulting to `dark`).
- **Rationale:** Previously `terminalDarkTheme` forced `.preferredColorScheme(.dark)` on the entire app, preventing an intentional Light mode while keeping a dark terminal pane.

### D6: Split-view routing via explicit `showsInlineOutput` flag
- **Decision:** Use `NavigationStack` on iPhone compact layouts with `showsInlineOutput: true`, and `NavigationSplitView` on macOS and iPad regular layouts with `showsInlineOutput: false`.
- **Rationale:** Inside a `NavigationSplitView` sidebar on iPad, SwiftUI overrides `horizontalSizeClass` to `.compact`, which caused the old app to render two Output panels simultaneously.

### D7: Custom procedural vector app icon
- **Decision:** Generate a crisp 1024×1024 master icon (plus Dark and Tinted iOS variants and all macOS 16–512@2x sizes) via Swift CoreGraphics into `Assets.xcassets/AppIcon.appiconset/` and `docs/assets/AppIcon-1024.png`, since the existing iconset contained zero image files.
- **Rationale:** Crisp vector rendering with zero external dependencies, matching fleet visual craft bar and HIG squircle margins.

### D8: Keep `ENABLE_ENHANCED_SECURITY` audit honest for pure-Swift app
- **Decision:** Keep existing hardened runtime/app sandbox/outgoing-network entitlements and strict compiler warnings. Do not invent unnecessary C/ObjC flags; document pure-Swift posture in `DECISIONS.md` and `README.md`. Verify `ENABLE_USER_SCRIPT_SANDBOXING` compatibility with `Inject Git Version` `git` invocations empirically.

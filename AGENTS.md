# AGENTS.md — RemoteExecute

Project-specific instructions for **RemoteExecute** (overrides workspace defaults where noted).

## Commands

- **Lint & format:** `make lint` (`swiftlint --strict` + `swiftformat --lint RemoteExecuteKit/Sources RemoteExecuteKit/Tests RemoteExecute RemoteExecuteTests`). Auto-format with `make format`.
- **Core package tests (fast, Foundation-only):** `make test-kit` (`swift test --package-path RemoteExecuteKit`).
- **App unit tests (Swift Testing):** `make test-mac` (`xcodebuild test -project RemoteExecute.xcodeproj -scheme RemoteExecute -destination 'platform=macOS' -skip-testing:RemoteExecuteUITests`).
- **Full build check:** `make check`.
- **Signed Release builds:** `make build-release` (macOS + generic iOS with `-allowProvisioningUpdates`).
- **Dead-code check:** `make dead-code` (uses `periphery` when installed).

## Architecture & Code Rules

- **Swift 6 strict concurrency** (`SWIFT_VERSION = 6.0`) with explicit `@MainActor` on view models/stores and `nonisolated` / `Sendable` on `LiveSSHClient`, NIO delegates, and channel handlers.
- Keep `NIOSSHHandler` and `ExecChannelHandler` confined to `channel.eventLoop` using `channel.pipeline.syncOperations.addHandler(...)` — never cross `Sendable` boundaries.
- **Foundation-only core:** Keep reusable validation, DTOs, TOFU known-host registry/store, profiles, history, output truncation, version info, and synthetic fixtures in `RemoteExecuteKit/` with zero SwiftUI/UIKit/AppKit/NIOSSH imports.
- **State management:** `@MainActor @Observable` (`AppModel`, `SettingsStore`, `SSHViewModel`). Do not reintroduce `ObservableObject`, `@StateObject`, `@ObservedObject`, `@EnvironmentObject`, `@AppStorage`, or Combine.
- **Security invariants:**
  - Never persist SSH passwords (`SSHConnectionProfile`, `SettingsStore`, and `CommandHistoryEntry` must exclude passwords).
  - Never replace `TOFUServerAuthDelegate` with an accept-all delegate.
  - Keep `RemoteExecuteKit` validation strict (trimmed host/username/command, port `1...65535`, timeout `5...600`).
- **UI conventions:**
  - Separate `View` structs per section with narrow inputs; avoid `NavigationView`, `.foregroundColor`, `.cornerRadius`, and force-unwraps.
  - Route inline output explicitly via `showsInlineOutput` (never rely on `horizontalSizeClass` inside a `NavigationSplitView` sidebar).
  - Follow `llmchat-mac-settings-ui` for macOS Settings (labeled **Add Host** button directly underneath the Hosts list, single Add/Edit sheet, visible pencil/trash buttons per row).
  - Keep demo fixtures strictly RFC 5737 / `.example.com` / `.example.net`.
- **Testing:** Use Swift Testing (`@Suite`, `@Test`, `#expect`) with TDD and mutation checks on critical invariants. No live network calls in unit tests.
- **One primary type per file**, 4-space indent, 120-col soft limit, sorted imports, no `print()` in production code, zero warnings in Debug and Release builds.

## Xcode Project, Signing & Versioning

- **Format:** Xcode 27.2+ JSON `project.xcproj` (never `project.pbxproj`, never XcodeGen). Canonicalize with `xcprojformatter --update RemoteExecute.xcodeproj` after edits.
- **Signing:** `Config/Signing.xcconfig` (`#include? "Local.xcconfig"`), gitignored `Config/Local.xcconfig` symlink to `/Users/vds/Config/Local.xcconfig`, committed `Config/Local.xcconfig.example` placeholder. Never commit `DEVELOPMENT_TEAM`.
- **Versioning (`Inject Git Version`):** Conditional script phase stamps `CFBundleShortVersionString` (`YYYY.M.D`), `CFBundleVersion` (`YYYYMMDDNN`), and `GitCommit` (short hash) **only when changed** to preserve the CodeSign seal. Target sets `ENABLE_USER_SCRIPT_SANDBOXING = NO` so `git` runs cleanly; project-level stays `YES`.
- **Deploy:** macOS bundles via `ditto` (never `cp -R`) and re-verify `codesign --verify --deep --strict`.

## Skills to Consult

Load relevant skills from `~/.agents/skills/` before editing:
`swiftui-specialist`, `swiftui-whats-new-27`, `modernize-tests`, `audit-xcode-security-settings`, `device-interaction`, `llmchat-mac-settings-ui`.

## Visibility & Privacy

- **Visibility tier:** `public_portfolio_existing`
- **Source of truth:** Gitea (`git@orangepi:vds/RemoteExecute.git`) with public GitHub push mirror (`vernonstinebaker/RemoteExecute`, `sync_on_commit: true`, `interval: "8h0m0s"`).
- **Portfolio:** `~/Programming/Websites/portfolio` (`index.html`, `projects/remoteexecute.html`, `assets/`, `data/stats-config.json`, `data/stats.js`) following `portfolio/AGENTS.md` and `portfolio/PLAN.md`.
- **License:** MIT (keep `LICENSE` intact).
- **Redaction:** Never commit private hostnames, LAN/Tailscale IPs, team IDs, UDIDs, personal device names, tokens, or local paths in code, fixtures, screenshots, or docs. Never mention Gitea, `orangepi`, or local paths in public portfolio HTML/SVG.
- **UI tests & screenshots:** Never boot Simulators or launch GUI apps interactively on the headless build host; stage in `/tmp` on the remote desktop Mac over SSH, boot one simulator at a time, and shut it down immediately afterward.

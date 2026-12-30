# AGENTS

1. Build: `xcodebuild -scheme RemoteExecute -configuration Debug build` (CI prefer Release). Incremental: rely on Xcode. Clean: `xcodebuild -scheme RemoteExecute clean`. All errors and warnings should be resolved.
2. Unit tests (Swift Testing package style): `xcodebuild -scheme RemoteExecuteTests -destination 'platform=macOS' test`. Single test: temporarily add `@_spi(Testing) import Testing` filter not yet scripted; instead isolate by editing the test file (few tests). UI tests: `xcodebuild -scheme RemoteExecuteUITests -destination 'platform=macOS' test`.
3. Lint/format: Use SwiftFormat or `swift-format` if added (not in repo yet). Keep 4-space indent, 120-col soft wrap, ordered imports: Swift std libs, Apple frameworks, third-party.
4. Imports: Omit `Foundation` where unused. Group with blank line between std/3rd-party. No wildcard imports. Keep `@testable import` only in test bundles.
5. Concurrency: Mark UI-facing view models `@MainActor`; background work via `Task.detached` only when isolation needed; otherwise prefer `Task {}`. Avoid capturing self strongly in async closures. Use `nonisolated` for delegate methods to prevent main actor isolation warnings.
6. Error handling: Prefer typed `enum : Error`; map NIOSSH / network errors to domain-specific `SSHClientError`. Surface user-facing strings only in ViewModel. Log with swift-log (`logger.info / .error`). Do not crash on network issues.
7. Types: Use `struct` for immutable value containers, `final class` for reference semantics (e.g., `SSHClient`). Keep config/result types `Sendable`.
8. Naming: camelCase for variables/functions, UpperCamelCase for types, `is/has/can` prefixes for booleans. Avoid abbreviations except established (URL, ID). Private helpers start with verbs.
9. UI: Keep SwiftUI Views small; extract subviews when > ~120 lines or distinct concern. State via `@StateObject` (owner) / `@ObservedObject` (consumer). Avoid business logic in Views.
10. Logging: Initialize one `Logger` per logical component with reverse-DNS label. No print() in production code.
11. Testing: Add expectations with `#expect(...)`. For performance, wrap in `measure {}` (XCTest). Do not rely on network in unit tests; mock SSH if added later.
12. Secrets: Never commit real hosts/passwords; current defaults are placeholders—replace in user-specific local config before sharing.
13. Formatting specifics: Trailing commas allowed in multiline collections, no trailing whitespace, newline at EOF. Keep access control explicit (`public` only where needed; internal default otherwise).
14. Dependency mgmt: Prefer SPM exact or upToNextMajor; review updates before bumping. Add new packages in project file plus `Package.resolved` consistency.
15. Performance: Reuse EventLoopGroup if adding more SSH operations; currently 1 thread is fine. Avoid blocking calls on main thread.
16. Safety: Validate user numeric inputs (e.g., port) early; never interpolate untrusted strings into shell without sanitization (only remote SSH here).
17. Code comments: Use doc comments `///` for public APIs; implementation comments sparingly for rationale, not restating code.
18. Branch strategy (suggested): feature/<short-desc>, PR with summary of WHY + screenshots for UI.
19. Future lint additions: Add SwiftFormat config `.swiftformat` and Git pre-commit running format + `swift build --target RemoteExecute`.
20. Cursor/Copilot rules: None present; if added under `.cursor/` or `.github/copilot-instructions.md`, merge here preserving precedence.

## Skills

Apple-published agent skills are installed in `~/.agents/skills/` (exported from Xcode 27 with `xcrun agent skills export`) and are auto-discovered by OpenCode. Load the relevant skill before working in its area — do not rely on training memory for these topics.

- **`swiftui-whats-new-27`** — SDK 27 SwiftUI changes. **Read before fixing any SwiftUI compile error after an SDK bump** — `@State` became a macro and the obvious fix is wrong (`references/state-macro.md`). Also `reorderable()` drag-to-reorder, `swipeActions()` outside `List`, toolbar overflow/visibility, `sheet(item:)` dialogs, `AsyncImage` caching.
- **`swiftui-specialist`** — Idiomatic SwiftUI — dataflow, `@Observable` invalidation, Environment/`@Entry`, animation, `ForEach`/`List` row identity, localization, soft-deprecated APIs.
- **`device-interaction`** — Verify UI on device or simulator — screenshots, UI hierarchy, touch interactions. Use when asked to confirm a UI change actually works.
- **`audit-xcode-security-settings`** — Audit and enable Xcode security build settings — compiler warnings, static analyzer checkers, Enhanced Security (pointer authentication, memory tagging, typed allocators, checked pointer arithmetic).

## Xcode project format

`RemoteExecute.xcodeproj` uses the Xcode 27.2 JSON project format (`project.xcproj`, not
`project.pbxproj`) — the preferred format across this workspace. `project.xcproj` is the
source of truth: edit it directly (hierarchical JSON, no UUID wrangling), then canonicalize
with `xcprojformatter --update RemoteExecute.xcodeproj`. For build settings,
targets, and groups prefer the `xcodeproj` CLI. Full reference: the workspace root `AGENTS.md`.


<!-- FLEET-STANDARDS-BEGIN -->
## Fleet Standards & Alignment (2026-12-29)

Reference repositories: `~/Programming/Swift/AGENTS.md`, `~/Programming/Swift/LLMChat`, `~/Programming/Swift/llmserverplus`, `~/Programming/Swift/Stationhouse`, and `~/Programming/Swift/fleet-docs`.

### Visibility & Privacy
- **Visibility tier:** Public + Portfolio (existing portfolio entry)
- **Source of truth:** Gitea (`git@orangepi:vds/RemoteExecute.git` — verify exact repo name) with GitHub push mirror (`sync_on_commit: true`, `interval: "8h0m0s"`).
- **Portfolio:** Update `~/Programming/Websites/portfolio` (`index.html`, `projects/`, `assets/`, `data/stats-config.json`, `data/stats.js`) following `portfolio/AGENTS.md` and `portfolio/PLAN.md`.
- **License:** MIT (keep existing `LICENSE` intact).
- **Redaction:** Never expose private hostnames, LAN/Tailscale IPs, team IDs, tokens, or personal paths in code, fixtures, screenshots, or docs. Never mention Gitea, `orangepi`, or local paths in public portfolio HTML/SVG.
- **Current remotes:** `git@github.com:vernonstinebaker/RemoteExecute.git, git@orangepi:vds/RemoteExecute.git`

### Skills to Consult
Load the relevant skills from `~/.agents/skills/` before editing code or tests:
`swiftui-specialist`, `swiftui-whats-new-27`, `modernize-tests`, `audit-xcode-security-settings`, `device-interaction`, `llmchat-mac-settings-ui` (for macOS Settings screens).

### Architecture & Code Style
- **Swift 6 strict concurrency**; target SDK 27 / current macOS & iOS deployment targets where feasible.
- **State management:** `@MainActor @Observable` (avoid `ObservableObject` and Combine for new/migrated state).
- **UI-free core logic:** Keep reusable parsers, models, networking, and DTOs Foundation-only (e.g., `<App>Kit` SwiftPM library) with zero SwiftUI/UIKit imports.
- **Testing:** Prefer **Swift Testing** (`@Suite`, `@Test`, `#expect`) following a strict TDD loop (Red → Green → Refactor) plus mutation checks on critical invariants.
- **Lint & format:** Match sibling Swift repos with `.swiftlint.yml` (`swiftlint --strict`) and `.swiftformat` (`swiftformat --lint`). One primary type per file; no force-unwraps in production code.
- **Authoritative plan:** Keep `PLAN.md` (including its Session Recovery & Status Ledger) updated at every milestone.
- **UI testing & screenshots:** Skip macOS/iOS UI tests (`*UITests` / `*MacUITests`) and interactive Simulator launches on the headless build host (to avoid taking over the screen); run UI tests and screenshot capture on the remote desktop Mac over SSH, staging in `/tmp`, and shut down booted simulators immediately afterward.

### Xcode Project, Signing & Versioning
- **Xcode project format:** Xcode 27.2 JSON `project.xcproj` (never `project.pbxproj`, never XcodeGen). Canonicalize with `xcprojformatter --update` after edits; use `xcodeproj` CLI for settings/targets/groups.
- **Signing:** Never commit `DEVELOPMENT_TEAM` in the project file. Use `Config/Signing.xcconfig` (`#include? "Local.xcconfig"`), a gitignored `Config/Local.xcconfig` symlink to `/Users/vds/Config/Local.xcconfig`, and a committed `Config/Local.xcconfig.example` placeholder (see `fleet-docs/docs/xcode-local-xcconfig.md`).
- **App versioning (`Inject Git Version`):** Conditional build phase writing `CFBundleShortVersionString` = `YYYY.M.D`, `CFBundleVersion` = `YYYYMMDDNN`, and `GitCommit` = short hash **only when changed** (preserving the incremental CodeSign seal). Display all three in Settings/About (see `fleet-docs/docs/app-versioning.md`). Deploy macOS bundles with `ditto` and verify `codesign --verify --deep --strict`.
- **App icon:** Add a custom app icon (`Assets.xcassets/AppIcon.appiconset/` + `docs/assets/AppIcon-1024.png`) if missing; **leave existing app icons untouched**.
- **Mandatory Release & deploy (nothing ends up tested but not deployed):** Build macOS Release with `-allowProvisioningUpdates`, verify `codesign --verify --deep --strict` and `Info.plist` version stamp, deploy to `/Applications/<AppName>.app` via `ditto` (never `cp -R`), and re-verify the seal. Build iOS/iPadOS Release for `generic/platform=iOS` with `-allowProvisioningUpdates`, verify the seal, and install onto every appropriate connected/paired physical device via `xcrun devicectl device install app` (logging in `NEEDS_HUMAN.md` only with exact errors if a device is offline/locked or portal signing fails). Never commit personal device names/UDIDs.
<!-- FLEET-STANDARDS-END -->

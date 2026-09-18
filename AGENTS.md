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

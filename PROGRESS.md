# RemoteExecute — Progress Log

## 2026-12-30 — Phase 0: Preflight & Baseline

- Verified workspace `/Users/vds/Programming/Swift/RemoteExecute` (`main` at `b501147`, dirty `AGENTS.md` and untracked `PLAN.md` from fleet prep — preserved).
- Verified remotes:
  - `origin`: `git@orangepi:vds/RemoteExecute.git` (public Gitea repo, default branch `main`).
  - `github`: `git@github.com:vernonstinebaker/RemoteExecute.git` (public GitHub repo, existing push mirror active with `sync_on_commit: true`, `interval: 8h0m0s`, `last_error: ""`).
- Verified toolchain:
  - Xcode 27.3 (`27C47`), Apple Swift 6.4.4.
  - `xcprojformatter` and `xcodeproj` available at `/Applications/Xcode.app/Contents/Developer/usr/bin/`.
  - `swiftlint 0.65.1`, `swiftformat 0.64.8`, `periphery`, `gt`, `gh`, `sips`, `iconutil`, Python Pillow all available.
  - Disk space: 418 GiB free locally; 300 GiB free on remote UI test Mac.
  - Remote UI test host reachable over SSH with Xcode 27.0 and iOS 26.5 / iOS 27.0 Simulators.
  - Physical devices discovered locally for final Release install (names/UDIDs omitted from repo files per privacy policy).
- Loaded skills from `~/.agents/skills/`: `swiftui-specialist`, `swiftui-whats-new-27`, `llmchat-mac-settings-ui`, `modernize-tests`, `device-interaction`, `audit-xcode-security-settings`.
- Inspected sibling repos (`LLMChat`, `llmserverplus`, `Stationhouse`, `HabitPlus`, `LLMServerControl`), `fleet-docs/docs/{app-versioning,xcode-local-xcconfig}.md`, and portfolio files (`portfolio/{AGENTS.md,PLAN.md,projects/remoteexecute.html,index.html,data/stats-config.json}`).
- Recorded baseline build results (`xcodebuild -project RemoteExecute.xcodeproj -scheme RemoteExecute -configuration Debug CODE_SIGNING_ALLOWED=NO build`):
  - macOS Debug: `BUILD SUCCEEDED` with 2 distinct compiler warnings:
    1. `SSHViewModel.swift:31:58` — call to main actor-isolated initializer `init(logger:)` in a synchronous nonisolated context (`#ActorIsolatedCall`).
    2. `SSHClient.swift:121,122,129` — conformance of `NIOSSHHandler` to `Sendable` is unavailable (error in Swift 6 language mode).
  - iOS Simulator Debug: `BUILD SUCCEEDED` with the exact same 2 warnings.
- Inspected existing gaps confirmed:
  - Missing `Config/Signing.xcconfig`, gitignored `Config/Local.xcconfig` symlink, and `Config/Local.xcconfig.example`.
  - Committed `DEVELOPMENT_TEAM = YOURTEAMID` in both project-level and target-level `project.xcproj`.
  - Missing `Inject Git Version` build phase and Settings/About version display.
  - Legacy `ObservableObject` / Combine (`@StateObject`, `@ObservedObject`, `@EnvironmentObject`, `NotificationCenter.publisher`).
  - `SWIFT_VERSION = 5.0` instead of `6.0`.
  - No automated test suite (`RemoteExecuteKit` / `RemoteExecuteTests`), no `.swiftlint.yml`, no `.swiftformat`, no `Makefile`.
  - Empty `AppIcon.appiconset` (no image assets).
  - Existing portfolio screenshots revealed UI bugs: wrapped `"Username\n:"` / `"Command\n:"` labels and duplicate inline Output box in iPad split-view sidebar.

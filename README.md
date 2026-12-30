# RemoteExecute

![RemoteExecute app icon](docs/assets/AppIcon-1024.png)

Swift SSH remote-command client for macOS, iOS, and iPadOS. Configure a connection (or pick a saved host profile), run a command over SSH (`NIOSSH`), and inspect separated `stdout`, `stderr`, exit status, duration, and host-key trust.

## Features

- **Swift 6 strict concurrency** with `@MainActor @Observable` state and a Foundation-only `RemoteExecuteKit` core library
- **Hardened SSH transport (`NIOSSH`)**:
  - SHA-256 **Trust-On-First-Use (TOFU)** host-key verification backed by `KnownHostStore`, with hard-fail mismatch detection and an explicit recovery sheet
  - Enforced connect/handshake/exec timeout deadline (`5–600 s`) and live cancellation
  - Separated `stdout` and `stderr` streams with bounded UTF-8 scalar-safe truncation (`512 KB` per stream)
  - Typed `SSHClientError` mapping with user-facing recovery guidance
- **Saved Hosts & Command History**:
  - Add, edit, and delete reusable connection profiles (passwords are strictly in-memory and never persisted)
  - Capped execution history (`50` entries) for instant recall and inspection
- **Adaptive multiplatform UI**:
  - macOS `NavigationSplitView` workspace with keyboard shortcuts (`⌘R` Run, `⌘.` Stop, `⌘K` Clear, `⌘⇧C` Copy Output, `⌘,` Settings) and fleet-style Settings sidebar (`General`, `Hosts`, `Known Hosts`, `Diagnostics`, `About`)
  - iPadOS split view (single output inspector) and compact iOS `NavigationStack` with inline output card
  - Independent **App Appearance** (`System` / `Light` / `Dark`) and **Terminal Palette** (`Dark Slate` / `Paper Light`)
- **Diagnostics & Version Metadata**:
  - `Verbose Logging` toggle wired to live in-app session diagnostics
  - Fleet commit-date versioning (`YYYY.M.D (YYYYMMDDNN, short-hash)`) stamped conditionally via `Inject Git Version` and displayed in Settings → About
- **Offline Demo Mode**: Launch with `--demo-fixtures` (plus optional `--demo-empty`, `--demo-error`, `--demo-mismatch`, `--demo-open-settings`, `--demo-settings-tab=hosts|knownHosts|diagnostics|about`, `--demo-open-history`, `--demo-appearance=light|dark`, `--demo-terminal=light|dark`) to exercise every screen with synthetic RFC 5737 / `example.com` data and no live SSH connections.

## Requirements

- Xcode 27+ / Swift 6 toolchain
- macOS 26+ / iOS 26+ / iPadOS 26+
- Network access to an SSH server with password authentication enabled (for live execution)

## Project Structure

- `RemoteExecuteKit/` — Foundation-only SwiftPM library (models, validation, TOFU known-host registry/store, profiles, history, output processing, version metadata, synthetic demo fixtures) + Swift Testing suite
- `RemoteExecute/` — SwiftUI app target (`LiveSSHClient`, `SettingsStore`, `SSHViewModel`, adaptive views, custom vector app icon)
- `RemoteExecuteTests/` — Hosted Swift Testing suite for `SSHViewModel` and `SettingsStore`
- `Config/` — `Signing.xcconfig` (`#include? "Local.xcconfig"`) and `Local.xcconfig.example` (never commit real team IDs)

## Signing & Building

1. Copy `Config/Local.xcconfig.example` to `Config/Local.xcconfig` (gitignored) and set `DEVELOPMENT_TEAM`, or pass `DEVELOPMENT_TEAM=...` on the CLI.
2. Open `RemoteExecute.xcodeproj` and select the `RemoteExecute` scheme, or run:

```bash
make lint          # swiftlint --strict + swiftformat --lint
make test-kit      # swift test --package-path RemoteExecuteKit
make test-mac      # hosted Swift Testing suite on macOS
make check         # build RemoteExecuteKit, macOS, and iOS Simulator
make build-release # signed Release builds for macOS and iOS
```

## Testing & Verification

- `RemoteExecuteKit`: 30 Swift Testing unit tests across 4 suites (validation, TOFU host keys, IPv6 canonicalization, UTF-8 scalar-safe truncation, binary decoding, corrupt JSON recovery, profile/history persistence, demo fixture privacy checks).
- `RemoteExecuteTests`: 8 Swift Testing tests covering `SettingsStore`, `SSHViewModel` validation, execution, stream filtering, mismatch routing, corrupt-store recovery, and stale-task cancellation.
- Mutation checks verified across core validation, TOFU mismatch, UTF-8 boundary, history cap, settings clear-on-off, debug log gating, and mismatch routing invariants.

## Honest Limitations

- **Password authentication only:** SSH key-pair and `ssh-agent` authentication are not yet implemented; the remote server must offer password authentication.
- **Non-interactive `exec` channels only:** No interactive PTY shell, ANSI escape-sequence rendering, or port forwarding yet.
- **No automatic live-host tests:** Unit and UI verification run against synthetic fixtures; live SSH behavior should be verified against a server you manage (see `NEEDS_HUMAN.md`).

## License and Support

This project is licensed under the MIT License (see [LICENSE](LICENSE)). The software is provided "as is", without warranty of any kind, including merchantability or fitness for a particular purpose. There is no guarantee of ongoing development, maintenance, or support.

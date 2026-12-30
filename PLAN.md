# RemoteExecute — Active Modernization Plan

This file is the single source of truth for fleet modernization and remediation of **RemoteExecute**. Read `AGENTS.md` first.

<!-- FLEET-LEDGER-BEGIN -->
## Session Recovery & Status Ledger — read this first

| Field | Value |
|---|---|
| Status | `in_progress` |
| Current phase | Phase 4: Final Release Build, Deploy, Gitea/GitHub Sync & Portfolio Publish |
| Next step | Commit final docs/screenshots, build & deploy signed Release macOS/iOS bundles, push to Gitea, sync GitHub mirror, update portfolio |
| Last verified commit | `7edab30` |
| Build/Test gate | `swiftlint --strict` (0), `swiftformat --lint` (0), `RemoteExecuteKit` (30/30), `RemoteExecuteTests` (8/8), 7/7 mutations killed, Release macOS/iOS (0 warnings, valid seals) |
| Last verification | 2026-12-30 — 5 QA/fix/polish rounds complete (30 issues tracked & resolved in `ISSUES.md`) |
| Files currently dirty | `docs/screenshots/`, `README.md`, `AGENTS.md`, `PROGRESS.md`, `NEEDS_HUMAN.md`, `PLAN.md` |
| Blockers | None |

**Status values:** `not_started` · `in_progress` · `blocked` · `phase_complete` · `done`.

### Agent handoff / recovery protocol

1. Read `AGENTS.md`, then this ledger.
2. Run `git status -sb` and `git log -5 --oneline`. Compare HEAD with **Last verified commit**.
3. If the tree is dirty, inspect the diff before changing anything; never discard unknown work.
4. Run the baseline build/test gate before making edits.
5. Work phase by phase following TDD (failing test → minimal fix → refactor → mutation check), updating this ledger and committing each working milestone.
<!-- FLEET-LEDGER-END -->

<!-- FLEET-MODERNIZATION-CHECKLIST-BEGIN -->
## Fleet Modernization & Compliance Checklist (2026-12-29)

### Phase 0: Preflight & Baseline
- [x] Read `AGENTS.md`, `~/Programming/Swift/AGENTS.md`, and the Status Ledger above
- [x] Inspect `git status -sb`, `git log -5 --oneline`, and any pre-existing dirty files
- [x] Record baseline build/test results in `PROGRESS.md` (and load relevant `~/.agents/skills/`)

### Phase 1: Standards, Signing & Tooling Gaps
- [x] Add `Config/Signing.xcconfig` (`#include? "Local.xcconfig"`), gitignored `Config/Local.xcconfig` symlink, and `Config/Local.xcconfig.example`
- [x] Remove committed `DEVELOPMENT_TEAM` from `project.xcproj` (inherit via `Config/Signing.xcconfig`)
- [x] Wire conditional `Inject Git Version` build phase (`YYYY.M.D`, `YYYYMMDDNN`, `GitCommit`) and display in Settings/About
- [x] Migrate `ObservableObject` / Combine view models to `@MainActor @Observable`
- [x] Add initial Swift Testing (`@Suite`, `@Test`, `#expect`) unit test suite (`RemoteExecuteKit`, 28/28 tests + 4/4 mutations killed; `RemoteExecuteTests`, 6/6 tests + 3/3 mutations killed)
- [x] Add `.swiftlint.yml` matching `LLMChat` / `llmserverplus` strict baseline
- [x] Add `.swiftformat` matching `LLMChat` / `llmserverplus`
- [x] Add `Makefile` targets (`lint`, `check`, `test`, `dead-code`) matching `LLMChat`

### Phase 2: Architecture & Test Modernization (TDD)
- [x] Audit existing features/tests before planning code changes (do not rewrite working logic needlessly)
- [x] Complete any `@Observable` and Swift Testing migrations with failing-test-first TDD + mutation checks
- [x] Remove unused code / compiler warnings; run `swiftlint --strict` and `swiftformat --lint`

### Phase 3: Craft, QA & Polish
- [x] Run 5 full test/fix/polish rounds: clean Release builds (0 warnings, `codesign --verify --deep --strict`), synthetic-fixture screenshots (Light/Dark, small/large windows, iPhone/iPad where supported), edge/error/offline stress tests, `ISSUES.md` fixes
- [x] Keep `README.md`, `DESIGN.md` (if UI app), `ISSUES.md`, `DECISIONS.md`, `PROGRESS.md`, and `NEEDS_HUMAN.md` current

### Phase 4: Visibility-Compliant Publishing
- [ ] Push `main` to Gitea (`orangepi`) source of truth
- [ ] Create/verify public GitHub push mirror (`sync_on_commit: true`, `interval: "8h0m0s"`) and confirm matching HEAD
- [ ] Update `~/Programming/Websites/portfolio` (`index.html`, `projects/`, `assets/`, `data/stats-config.json`, `data/stats.js`) following `portfolio/AGENTS.md` and `portfolio/PLAN.md`
<!-- FLEET-MODERNIZATION-CHECKLIST-END -->

# RemoteExecute — Design System & Craft Notes

## Visual Identity

RemoteExecute adopts a focused, midnight-slate terminal aesthetic inspired directly by its custom vector app icon:
- **Primary Accent:** Deep Teal-Cyan (`#149EAD` adaptive, brightening to `#2ED4BF` inside dark terminal chrome)
- **Warning / TOFU Accent:** Warm Amber (`#E68F21` for newly trusted host keys, truncation notices, and caution banners)
- **Status Colors:** Emerald green (`exit 0`, verified host key), Crimson red (non-zero exit, validation error, host-key mismatch)
- **Independent Appearance & Terminal Palette:**
  - **App Appearance** defaults to `System` (supporting intentional Light and Dark appearances cleanly)
  - **Terminal Palette** (`Dark Slate` / `Paper Light`) styles the output inspector independently so users can keep a dark `#0E151E` terminal pane inside Light mode or use high-contrast Paper Light (`#F4F7FA`) outdoors.

## Layout & Platform Citizenship

- **macOS (`NavigationSplitView`, min 780×540):**
  - Left sidebar (310–420 pt): Saved Hosts chip strip, stacked Connection card (`Host`, `Port`, `Username`, `Password` with reveal toggle and `"Passwords stay in memory only"` note), and Command composer with recent command chips and Run/Stop button.
  - Right detail: Full-bleed Output Inspector with status bar (`Exit` badge, duration, line/byte count, TOFU trust pill), segmented stream picker (`All` / `stdout` / `stderr`), selectable monospaced terminal scroll view, Copy/Clear toolbar actions, and keyboard shortcut hints in the empty state.
  - Menu commands: `⌘R` Run Command, `⌘.` Stop Command, `⌘K` Clear Output, `⌘⇧C` Copy Output, `⌘,` Settings.
  - Settings window follows the shared `llmchat-mac-settings-ui` shell (`HStack` sidebar with `matchedGeometryEffect` selection, 1pt divider, `SettingsHeader`, `GlassSurface`/`InputSurface` cards): General, Hosts (labeled **Add Host** button directly underneath the list, single Add/Edit sheet, visible pencil & trash icon buttons per row), Known Hosts (TOFU SHA-256 fingerprints with delete/clear), Diagnostics (live log viewer controlled by Verbose Logging), and About (version, build, commit hash, security posture).
- **iPadOS (`NavigationSplitView`):**
  - Explicit `showsInlineOutput: false` prevents the duplicate Output box caused by `horizontalSizeClass` switching to `.compact` inside split-view sidebars.
  - Settings and History present as native sheets.
- **iOS Compact (`NavigationStack`):**
  - Single-column scrollable composer with an embedded inline Output card (`showsInlineOutput: true`).
  - Stacked field labels prevent wrapping (`Username:`, `Command:`).

## Typography, Motion & Accessibility

- Numeric metrics (ports, exit codes, execution duration, line counts, byte counts, timeout, version/build numbers) use `.monospacedDigit()`.
- Hostnames, commands, fingerprints, and terminal output use `.monospaced` with `.textSelection(.enabled)` where users inspect or copy values.
- Execution button transitions check `@Environment(\.accessibilityReduceMotion)` before animating.
- Every control, icon button, status badge, host chip, and field carries explicit VoiceOver labels/traits and stable accessibility identifiers.
- Distinct states polished across all screens: first-launch / empty (no saved hosts, no output, no history, no known hosts, no logs), loading (spinner + Cancel button), stderr / non-zero exit / truncated output, offline/error alert with recovery suggestion, and host-key mismatch security sheet.

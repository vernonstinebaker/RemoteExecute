# RemoteExecute — Items Requiring Human Verification

- **Live SSH server check:** Automated unit and UI verification ran exclusively against synthetic RFC 5737 / `example.com` fixtures (`DemoSSHClient`). When convenient, verify a live connection against an SSH server you manage with password authentication enabled:
  - First connection displays `New host key trusted (TOFU)` and pins the SHA-256 fingerprint under Settings → Known Hosts.
  - Subsequent connections show `Host key verified`.
  - Intentional key mismatch triggers the `Remote Host Key Changed` security warning sheet and blocks execution until explicitly re-trusted.
  - Long-running/unreachable host respects the configured timeout (`5–600 s`) and `Stop` cancels cleanly.
- **macOS window screenshots:** During headless remote verification over SSH, `screencapture -l` reported `could not create image from window` (Screen Recording TCC permission required for SSH sessions). Both macOS Debug and signed Release builds compiled with zero warnings and launched cleanly.
- **Secondary physical tablet:** One paired iPad mini reported `unavailable` during `devicectl` install; the Release app installed cleanly on the connected iPad Pro and paired iPhone.

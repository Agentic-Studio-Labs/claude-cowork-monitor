# Changelog

## v0.1.1 — 2026-04-17

- Split the single clipboard prompt into two context-aware variants:
  - **Cowork-VM (Linux)** — commands for inside the local Cowork VM
  - **macOS Terminal (local)** — macOS-safe paths, scoped `find ~` to avoid SIP noise
- README: added "About the two clipboard prompts" section explaining when to use each

## v0.1.0 — 2026-04-17

Initial release.

- SwiftBar plugin for Claude Desktop / Cowork disk monitoring
- Headline metric tracks `sessiondata.img` (actual workspace fill)
- Color-coded thresholds: 🟢 < 70%, 🟡 70–89%, 🔴 ≥ 90%
- Actions: refresh, copy VM disk-check prompt, open support folder, clean Electron caches, reset VM, launch Claude
- `install.sh` for one-command setup

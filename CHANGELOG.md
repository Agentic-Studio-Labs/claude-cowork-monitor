# Changelog

## v0.2.0 — 2026-04-17

- **Breaking:** removed all interactive actions from the menu. The plugin is
  now strictly read-only — no buttons for refresh, copy-to-clipboard, open
  Finder, clean caches, reset VM, or launch Claude.
- Removed `prompts/` directory and `~/.claude-cowork-monitor/prompts/` runtime
  install path.
- Simplified `install.sh` back to plugin-only install.
- Rewrote README to emphasize the observe-only design and moved action
  commands into a "Recovery recipes" section for manual use.

## v0.1.2 — 2026-04-17

- Move clipboard prompts into plain text files under `prompts/`, installed to
  `~/.claude-cowork-monitor/prompts/`. Plugin now `cat`s them to `pbcopy`
  instead of embedding them in nested shell escape sequences. Fixes a bug
  where `tail -10\n` was being mangled into `tail -10n` by the multi-layer
  quoting, causing `tail: illegal option -- -10n` when the prompt was run.
- `install.sh` now also copies prompt files.
- Use `tail -n 10` / `head -n 20` and `-prune -print` for clarity /
  portability (no behavioural change on GNU find, more correct on BSD find).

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

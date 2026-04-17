# claude-cowork-monitor

A SwiftBar plugin that puts a Claude Desktop / Cowork disk-usage indicator in your macOS menu bar, with one-click actions to clean caches or reset a wedged Cowork VM.

Claude Cowork runs your workspace inside a lightweight VM backed by a disk image at `~/Library/Application Support/Claude/vm_bundles/claudevm.bundle/`. When that image fills up, Cowork can get stuck — bash inside the VM can't even spawn, because `mkdir /tmp/xxx` fails — and you get the cryptic:

> Cowork's workspace disk is nearly full (0 B free of 9.7 GB).

Claude Desktop doesn't currently expose a gauge or early warning. This plugin fills that gap.

## Features

- **Menu bar indicator** — color-coded workspace fill (🟢 / 🟡 / 🔴) with live size
- **Dropdown details** — rootfs vs. sessiondata image sizes, host disk free, Electron cache sizes, app running/stopped status, VM creation date
- **One-click actions:**
  - Copy a **Cowork-VM** disk-check prompt (Linux commands, paste into an active Cowork workspace)
  - Copy a **macOS Terminal** disk-check prompt (local commands, macOS-safe paths)
  - Open `~/Library/Application Support/Claude` in Finder
  - Clean Electron caches (safe, reclaims ~2 GB on host)
  - Reset Cowork VM (quits Claude, deletes `vm_bundles`, confirmation dialog + completion notification)
  - Launch Claude

## Screenshot

```
🟢 Cowork 247.1M/10G      ← in macOS menu bar

─── Dropdown ───
Cowork VM Bundle
  workspace (sessiondata): 247.1M  (2%)
  rootfs (pre-allocated):  10.0G
  bundle total:            11.9G
  VM created:              2026-04-17

Host Disk
  51Gi free of 460Gi (88% used)

App Caches
  Cache                      1015.9M
  Code Cache                 164.6M
  local-agent-mode-sessions  1003.3M
  claude-code                194.5M
  TOTAL on disk              14.6G

✓ Claude Desktop running

Actions
  Refresh now
  Copy Cowork-VM disk check prompt (Linux)
  Copy macOS Terminal disk check (local)
  Open Claude support folder
  Clean Electron caches (safe)
  Reset Cowork VM…
  Launch Claude
```

## Requirements

- macOS (tested on 15+)
- [SwiftBar](https://github.com/swiftbar/SwiftBar) — `brew install --cask swiftbar`
- Bash (ships with macOS)

## Install

### Quick install

```bash
git clone https://github.com/<your-username>/claude-cowork-monitor.git
cd claude-cowork-monitor
./install.sh
```

The installer will:

1. Copy the plugin into `~/Library/Application Support/SwiftBar/Plugins/` (SwiftBar's default)
2. Make it executable
3. Tell SwiftBar to refresh

### Manual install

```bash
cp plugins/claude-cowork.5m.sh "$HOME/Library/Application Support/SwiftBar/Plugins/"
chmod +x "$HOME/Library/Application Support/SwiftBar/Plugins/claude-cowork.5m.sh"
```

Then open SwiftBar → **Preferences → Plugin Folder** → point it at that folder (if not already).

### Custom location

If you keep SwiftBar plugins elsewhere (e.g. `~/swiftbar-plugins`):

```bash
PLUGIN_DIR="$HOME/swiftbar-plugins" ./install.sh
```

## How it reads workspace usage

The plugin inspects two files inside `claudevm.bundle/`:

| File | What it is | Used as indicator? |
|---|---|---|
| `rootfs.img` | VM root filesystem — **pre-allocated** to ~10 GB on creation | No (size on host stays fixed regardless of actual fill) |
| `sessiondata.img` | Workspace / session data — **grows with actual use** | ✅ Yes — this is the headline metric |

The menu bar and threshold colors track `sessiondata.img`. Color thresholds:

- 🟢 Green: under 70%
- 🟡 Yellow: 70–89%
- 🔴 Red: 90%+

## Caveat: host file size lag

macOS sparse image files don't always TRIM immediately when you delete files inside the VM. Size on disk is **directionally accurate** but can lag actual freed space by a shutdown cycle. For authoritative numbers, use the "Copy VM disk check prompt" action and run `df -h` inside Cowork itself.

## About the two clipboard prompts

There are two "Copy disk check" actions because Claude's shell can run in different contexts and the right diagnostic commands differ:

| Action | Where to paste | Why |
|---|---|---|
| **Cowork-VM (Linux)** | An active Cowork workspace chat | Commands run inside the local Linux VM — `find /` is fine, `~/.npm` etc. exist |
| **macOS Terminal (local)** | Your Mac's Terminal | Uses macOS-safe paths (`~/Library/Caches`, `~/Library/Application Support/Claude`) and scopes `find` to `~` to avoid SIP noise |

If you paste the VM prompt into a regular Claude chat (no Cowork workspace), Claude's shell is a **remote Anthropic sandbox**, not your Mac or your Cowork VM — the output won't reflect your real disk. Use the Terminal prompt instead.

## Refresh interval

The `.5m.` in the filename (`claude-cowork.5m.sh`) means "refresh every 5 minutes." Rename to change:

- `.1m.sh` — every minute
- `.30s.sh` — every 30 seconds
- `.1h.sh` — every hour

## Known paths

Everything this plugin reads:

- `~/Library/Application Support/Claude/vm_bundles/claudevm.bundle/rootfs.img`
- `~/Library/Application Support/Claude/vm_bundles/claudevm.bundle/sessiondata.img`
- `~/Library/Application Support/Claude/vm_bundles/claudevm.bundle/machineIdentifier`
- `~/Library/Application Support/Claude/Cache`
- `~/Library/Application Support/Claude/Code Cache`
- `~/Library/Application Support/Claude/local-agent-mode-sessions`
- `~/Library/Application Support/Claude/claude-code`
- `/Applications/Claude.app/Contents/Info.plist`

No files outside `~/Library/Application Support/Claude/` are touched, except by user-invoked actions.

## What the "Reset Cowork VM" action actually does

Equivalent of running:

```bash
osascript -e 'display dialog "Reset Cowork VM?…" buttons {"Cancel","Reset"} default button 1'
osascript -e 'tell application "Claude" to quit'
sleep 3
pkill -f 'Claude.app' 2>/dev/null
rm -rf "$HOME/Library/Application Support/Claude/vm_bundles"
osascript -e 'display notification "Cowork VM reset complete"…'
```

On next Claude Desktop launch, Cowork rebuilds a fresh VM. **Any data stored only inside the VM is lost** — commit and push first.

## Troubleshooting

**Plugin shows `⚪ Cowork: n/a`**
The VM bundle doesn't exist yet. Launch Cowork once to create it.

**Menu bar shows 🔴 right after a reset**
Make sure you ran the latest version of the plugin — an older version keyed off `rootfs.img` which is pre-allocated at 10 GB. The current version uses `sessiondata.img`.

**Cowork is wedged and bash won't start inside the VM**
This is the exact problem the plugin exists to prevent. Use the "Reset Cowork VM" action — it operates from the host, so it works even when the VM is unresponsive.

## License

MIT — see [LICENSE](LICENSE).

## Contributing

Issues and PRs welcome. A few ideas that haven't been built yet:

- Linux / Windows equivalents (Cowork stores VM bundles at different paths per-OS)
- Optional Notification Center alert when threshold crosses
- `--json` mode for other statusline tools (Übersicht, [starship](https://starship.rs/), tmux, etc.)
- History / trend graph of workspace fill over time

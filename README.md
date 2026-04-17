# claude-cowork-monitor

A lightweight, read-only SwiftBar plugin that puts a Claude Desktop / Cowork disk-usage indicator in your macOS menu bar.

Claude Cowork runs your workspace inside a lightweight VM backed by a disk image at `~/Library/Application Support/Claude/vm_bundles/claudevm.bundle/`. When that image fills up, Cowork can get stuck — bash inside the VM can't even spawn, because `mkdir /tmp/xxx` fails — and you get the cryptic:

> Cowork's workspace disk is nearly full (0 B free of 9.7 GB).

Claude Desktop doesn't currently expose a gauge or early warning. This plugin fills that gap.

## Features

- **Menu bar indicator** — color-coded workspace fill (🟢 / 🟡 / 🔴) with live size
- **Dropdown details:**
  - `rootfs.img` (pre-allocated) and `sessiondata.img` (actual workspace fill) sizes
  - Host disk free / used
  - Electron cache sizes (`Cache`, `Code Cache`, `local-agent-mode-sessions`, `claude-code`)
  - Total on-disk footprint of `~/Library/Application Support/Claude`
  - Claude Desktop running status
  - VM creation date

The plugin is intentionally **read-only** — it observes, it does not touch anything. For actions like cleaning caches or resetting the VM, run the commands yourself in Terminal (see [Recovery recipes](#recovery-recipes) below).

## Screenshot

```
🟢 Cowork 248M/10G      ← in macOS menu bar

─── Dropdown ───
Cowork VM Bundle
  workspace (sessiondata): 248.2M  (2%)
  rootfs (pre-allocated):  10.0G
  bundle total:            11.9G
  VM created:              2026-04-17

Host Disk
  51Gi free of 460Gi (88% used)

App Caches
  Cache                      1014.8M
  Code Cache                 164.6M
  local-agent-mode-sessions  1003.1M
  claude-code                194.5M
  TOTAL on disk              14.6G

✓ Claude Desktop running
```

## Requirements

- macOS (tested on 15+)
- [SwiftBar](https://github.com/swiftbar/SwiftBar) — `brew install --cask swiftbar`
- Bash (ships with macOS)

## Install

### Quick install

```bash
git clone https://github.com/Agentic-Studio-Labs/claude-cowork-monitor.git
cd claude-cowork-monitor
./install.sh
```

The installer copies the plugin into `~/Library/Application Support/SwiftBar/Plugins/`, makes it executable, and nudges SwiftBar to refresh.

### Manual install

```bash
cp plugins/claude-cowork.5m.sh "$HOME/Library/Application Support/SwiftBar/Plugins/"
chmod +x "$HOME/Library/Application Support/SwiftBar/Plugins/claude-cowork.5m.sh"
```

Then open SwiftBar → **Preferences → Plugin Folder** and point it at that folder (if it isn't already).

### Custom plugin folder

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

macOS sparse image files don't always TRIM immediately when you delete files inside the VM. Size on disk is **directionally accurate** but can lag actual freed space by a shutdown cycle. For authoritative numbers, ask Claude inside an active Cowork workspace to run `df -h`.

## Refresh interval

The `.5m.` in the filename (`claude-cowork.5m.sh`) means "refresh every 5 minutes." Rename to change:

- `.1m.sh` — every minute
- `.30s.sh` — every 30 seconds
- `.1h.sh` — every hour

## Paths read

Everything this plugin reads — nothing else, nothing is written:

- `~/Library/Application Support/Claude/vm_bundles/claudevm.bundle/rootfs.img`
- `~/Library/Application Support/Claude/vm_bundles/claudevm.bundle/sessiondata.img`
- `~/Library/Application Support/Claude/vm_bundles/claudevm.bundle/machineIdentifier`
- `~/Library/Application Support/Claude/Cache`
- `~/Library/Application Support/Claude/Code Cache`
- `~/Library/Application Support/Claude/local-agent-mode-sessions`
- `~/Library/Application Support/Claude/claude-code`
- `/Applications/Claude.app/Contents/Info.plist`

## Recovery recipes

When the menu bar goes 🟡 or 🔴, these are the commands to run manually.

### Ask Cowork what's eating space (from inside an active workspace)

```
df -h
du -sh ~/.cache ~/.npm ~/.local ~/.cargo 2>/dev/null | sort -h
find / -size +100M -type f 2>/dev/null | head -n 20
find / -type d -name node_modules -prune -print 2>/dev/null | xargs -I {} du -sh {} 2>/dev/null | sort -h | tail -n 10
```

### Typical cleanup (inside Cowork)

```
npm cache clean --force
pip cache purge
rm -rf ~/.cache/* /tmp/node-compile-cache
find ~ -type d -name node_modules -prune -exec rm -rf {} +
df -h
```

### Clean Electron caches (from Mac Terminal, safe)

```bash
rm -rf ~/Library/Application\ Support/Claude/Cache/*
rm -rf ~/Library/Application\ Support/Claude/Code\ Cache/*
rm -rf ~/Library/Application\ Support/Claude/local-agent-mode-sessions/*
```

Reclaims a couple of GB on the host. No impact on the Cowork VM.

### Full VM reset (last resort)

Commit and push anything inside the VM first — this deletes the VM.

```bash
osascript -e 'tell application "Claude" to quit'
sleep 3
pkill -f 'Claude.app' 2>/dev/null
rm -rf ~/Library/Application\ Support/Claude/vm_bundles
open -a Claude
```

On next launch, Cowork rebuilds a fresh VM. **Anything stored only inside the VM is lost.**

## Troubleshooting

**Plugin shows `⚪ Cowork: n/a`**
The VM bundle doesn't exist yet. Launch Cowork once to create it.

**Cowork is wedged and bash won't start inside the VM**
This is the exact problem this plugin exists to warn you about before it happens. If it did happen, use the full VM reset recipe above — it operates from the Mac host, so it works even when the VM is unresponsive.

## License

MIT — see [LICENSE](LICENSE).

## Contributing

Issues and PRs welcome. A few ideas that haven't been built yet:

- Linux / Windows equivalents (Cowork stores VM bundles at different paths per-OS)
- Optional Notification Center alert when threshold crosses
- `--json` mode for other statusline tools (Übersicht, [starship](https://starship.rs/), tmux, etc.)
- History / trend graph of workspace fill over time

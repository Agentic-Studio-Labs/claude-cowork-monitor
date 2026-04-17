#!/usr/bin/env bash
# install.sh — install claude-cowork-monitor SwiftBar plugin
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PLUGIN_SRC="$SCRIPT_DIR/plugins/claude-cowork.5m.sh"
PLUGIN_DIR="${PLUGIN_DIR:-$HOME/Library/Application Support/SwiftBar/Plugins}"

if [ ! -f "$PLUGIN_SRC" ]; then
  echo "Error: plugin not found at $PLUGIN_SRC" >&2
  exit 1
fi

mkdir -p "$PLUGIN_DIR"
cp "$PLUGIN_SRC" "$PLUGIN_DIR/"
chmod +x "$PLUGIN_DIR/claude-cowork.5m.sh"

echo "✓ Installed plugin to: $PLUGIN_DIR/claude-cowork.5m.sh"

# Nudge SwiftBar to refresh if running
if pgrep -x SwiftBar >/dev/null 2>&1; then
  echo "✓ SwiftBar is running — refreshing plugins"
  osascript -e 'tell application "SwiftBar" to quit' 2>/dev/null || true
  sleep 1
  open -a SwiftBar 2>/dev/null || true
else
  cat <<EOF

SwiftBar is not running. Either:
  1. Install it:   brew install --cask swiftbar
  2. Launch it:    open -a SwiftBar

Then in SwiftBar → Preferences → General → Plugin Folder:
  $PLUGIN_DIR

EOF
fi

echo
echo "Done. Look for 🟢/🟡/🔴 Cowork … in your menu bar."

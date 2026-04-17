#!/usr/bin/env bash
# <bitbar.title>Claude Cowork Monitor</bitbar.title>
# <bitbar.version>v1.0</bitbar.version>
# <bitbar.author>jm</bitbar.author>
# <bitbar.desc>Shows Claude Desktop / Cowork VM disk usage and quick actions.</bitbar.desc>
# <bitbar.dependencies>bash</bitbar.dependencies>
# <swiftbar.hideAbout>false</swiftbar.hideAbout>
# <swiftbar.hideRunInTerminal>true</swiftbar.hideRunInTerminal>

CLAUDE_DIR="$HOME/Library/Application Support/Claude"
VM_BUNDLE="$CLAUDE_DIR/vm_bundles/claudevm.bundle"
VM_CAP_GB=10

size_bytes() {
  [ -e "$1" ] || { echo 0; return; }
  if [ -d "$1" ]; then
    du -sk "$1" 2>/dev/null | awk '{print $1*1024}'
  else
    stat -f%z "$1" 2>/dev/null || echo 0
  fi
}

human() {
  awk -v b="$1" 'BEGIN{
    s="B K M G T"; split(s,a," ");
    i=1; while (b>=1024 && i<5){ b/=1024; i++ }
    printf (i==1?"%d%s":"%.1f%s"), b, a[i]
  }'
}

VM_CAP_B=$(( VM_CAP_GB * 1024 * 1024 * 1024 ))

if [ -d "$VM_BUNDLE" ]; then
  ROOTFS_B=$(size_bytes "$VM_BUNDLE/rootfs.img")
  SESSION_B=$(size_bytes "$VM_BUNDLE/sessiondata.img")
  TOTAL_B=$(size_bytes "$CLAUDE_DIR/vm_bundles")

  # sessiondata.img grows with actual workspace usage
  # rootfs.img is pre-allocated and not a reliable fill indicator
  SESSION_PCT=$(( SESSION_B * 100 / VM_CAP_B ))

  if [ "$SESSION_PCT" -ge 90 ]; then
    ICON="🔴"
  elif [ "$SESSION_PCT" -ge 70 ]; then
    ICON="🟡"
  else
    ICON="🟢"
  fi

  echo "$ICON Cowork $(human $SESSION_B)/${VM_CAP_GB}G"
else
  echo "⚪ Cowork: n/a"
  ROOTFS_B=0; SESSION_B=0; TOTAL_B=0; SESSION_PCT=0
fi

echo "---"

echo "Cowork VM Bundle | size=13"
if [ -d "$VM_BUNDLE" ]; then
  scol="green"; [ "$SESSION_PCT" -ge 70 ] && scol="orange"; [ "$SESSION_PCT" -ge 90 ] && scol="red"

  printf "  workspace (sessiondata): %s  (%d%%) | color=%s font=Menlo\n" "$(human $SESSION_B)" "$SESSION_PCT" "$scol"
  printf "  rootfs (pre-allocated):  %s | color=gray font=Menlo\n" "$(human $ROOTFS_B)"
  printf "  bundle total:            %s | font=Menlo\n" "$(human $TOTAL_B)"

  if [ -f "$VM_BUNDLE/machineIdentifier" ]; then
    CREATED=$(stat -f "%Sm" -t "%Y-%m-%d" "$VM_BUNDLE/machineIdentifier")
    printf "  VM created:              %s | font=Menlo\n" "$CREATED"
  fi
else
  echo "  (VM not initialized) | color=gray"
fi

echo "---"

echo "Host Disk | size=13"
df -h "$HOME" | awk 'NR==2 {
  printf "  %s free of %s (%s used) | font=Menlo\n", $4, $2, $5
}'

echo "---"

echo "App Caches | size=13"
for sub in "Cache" "Code Cache" "local-agent-mode-sessions" "claude-code"; do
  path="$CLAUDE_DIR/$sub"
  if [ -e "$path" ]; then
    sz=$(size_bytes "$path")
    printf "  %-26s %s | font=Menlo\n" "$sub" "$(human $sz)"
  fi
done
TOTAL_FP=$(size_bytes "$CLAUDE_DIR")
printf "  %-26s %s | font=Menlo\n" "TOTAL on disk" "$(human $TOTAL_FP)"

echo "---"

RUNNING=$(pgrep -f "Claude.app" | head -1)
if [ -n "$RUNNING" ]; then
  echo "✓ Claude Desktop running | color=green"
else
  echo "○ Claude Desktop not running | color=gray"
fi

echo "---"

echo "Actions | size=13"

echo "  Refresh now | refresh=true"

echo "  Copy Cowork-VM disk check prompt (Linux) | bash=/bin/bash param1=-c param2=\"printf 'Run these inside the Cowork VM and show me the output:\\\\n\\\\ndf -h\\\\ndu -sh ~/.cache ~/.npm ~/.local ~/.cargo 2>/dev/null | sort -h\\\\nfind / -size +100M -type f 2>/dev/null | head -20\\\\nfind / -type d -name node_modules 2>/dev/null | xargs -I {} du -sh {} 2>/dev/null | sort -h | tail -10' | pbcopy && osascript -e 'display notification \\\"Paste into an active Cowork workspace\\\" with title \\\"Copied to clipboard\\\"'\" terminal=false"

echo "  Copy macOS Terminal disk check (local) | bash=/bin/bash param1=-c param2=\"printf '# Run in your Mac Terminal:\\\\ndf -h\\\\ndu -sh ~/Library/Caches ~/Library/Application\\\\\\\\ Support/Claude ~/.npm ~/.cargo ~/.cache 2>/dev/null | sort -h\\\\nfind ~ -size +500M -type f 2>/dev/null | head -20\\\\nfind ~ -type d -name node_modules -prune 2>/dev/null | xargs -I {} du -sh {} 2>/dev/null | sort -h | tail -10\\\\n' | pbcopy && osascript -e 'display notification \\\"Paste into Terminal\\\" with title \\\"Copied to clipboard\\\"'\" terminal=false"

echo "  Open Claude support folder | bash=/usr/bin/open param1=\"$CLAUDE_DIR\" terminal=false"

echo "  Clean Electron caches (safe) | bash=/bin/bash param1=-c param2=\"rm -rf '$CLAUDE_DIR/Cache'/* '$CLAUDE_DIR/Code Cache'/* '$CLAUDE_DIR/local-agent-mode-sessions'/*\" terminal=false refresh=true"

echo "  Reset Cowork VM… | color=red"
echo "  -- Quit Claude + delete vm_bundles | bash=/bin/bash param1=-c param2=\"osascript -e 'display dialog \\\"Reset Cowork VM? You will lose anything stored only inside the VM.\\\" buttons {\\\"Cancel\\\",\\\"Reset\\\"} default button 1' && osascript -e 'tell application \\\"Claude\\\" to quit' ; sleep 3 ; pkill -f 'Claude.app' 2>/dev/null ; rm -rf '$CLAUDE_DIR/vm_bundles' && osascript -e 'display notification \\\"Cowork VM reset complete\\\" with title \\\"Claude Doctor\\\"'\" terminal=false refresh=true"

echo "  Launch Claude | bash=/usr/bin/open param1=-a param2=Claude terminal=false"

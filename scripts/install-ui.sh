#!/usr/bin/env bash
# Install Cachypods Liquid Glass QML module into the active Quickshell liquid-glass config.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
XDG_CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
SHELL_DIR="${XDG_CONFIG_HOME}/quickshell/liquid-glass"
LINK_PATH="${SHELL_DIR}/pods"
BIN_DIR="${HOME}/.local/bin"

if [[ $EUID -eq 0 ]]; then
  echo "Run this installer as your desktop user, without sudo." >&2
  exit 1
fi

if [[ ! -d "$SHELL_DIR" ]]; then
  echo "[cachypods] liquid-glass Quickshell directory not found at $SHELL_DIR" >&2
  exit 1
fi

mkdir -p "$BIN_DIR"

# Link QML module into liquid-glass/pods
if [[ -L "$LINK_PATH" || ! -e "$LINK_PATH" ]]; then
  ln -sfn "$ROOT/qml" "$LINK_PATH"
  echo "[cachypods] Linked $LINK_PATH -> $ROOT/qml"
else
  echo "[cachypods] $LINK_PATH exists and is not a symlink; leaving it untouched." >&2
fi

# Install CLI helper
install -m 0755 "$ROOT/scripts/cachypods-ctl" "$BIN_DIR/cachypods-ctl"
echo "[cachypods] Installed $BIN_DIR/cachypods-ctl"

# Remind if MacBar.qml is already wired
if grep -q 'CachypodsPanel' "$SHELL_DIR/bar/MacBar.qml" 2>/dev/null; then
  echo "[cachypods] MacBar.qml already includes Cachypods integration."
else
  echo "[cachypods] Note: Add Cachypods to $SHELL_DIR/bar/MacBar.qml to show it in your menu bar."
fi

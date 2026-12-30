#!/usr/bin/env bash
# End-to-end installer for Cachypods on CachyOS (Hyprland + Quickshell liquid-glass).
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
echo "[cachypods] Installing daemon and Liquid Glass UI..."
"$ROOT/scripts/install-daemon.sh"
"$ROOT/scripts/install-ui.sh"
echo "[cachypods] Done. Run 'cachypods-ctl check' to verify."

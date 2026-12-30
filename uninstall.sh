#!/usr/bin/env bash
set -euo pipefail

echo "[cachypods] Uninstalling..."

if systemctl --user list-unit-files librepods.service >/dev/null 2>&1; then
  systemctl --user disable --now librepods.service 2>/dev/null || true
fi

rm -f "$HOME/.local/bin/librepods" "$HOME/.local/bin/librepods-ctl" "$HOME/.local/bin/cachypods-ctl"
rm -f "$HOME/.local/share/applications/me.kavishdevar.librepods.desktop"
rm -f "$HOME/.local/share/icons/hicolor/scalable/apps/librepods.svg"
rm -f "$HOME/.local/share/systemd/user/librepods.service"
rm -f "$HOME/.local/share/openpods/translations/openpods_tr.qm"
systemctl --user daemon-reload 2>/dev/null || true

XDG_CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
if [[ -L "$XDG_CONFIG_HOME/quickshell/liquid-glass/pods" ]]; then
  rm -f "$XDG_CONFIG_HOME/quickshell/liquid-glass/pods"
fi

read -r -p "Remove pairing secrets ~/.config/AirPodsTrayApp and state ~/.local/state/librepods? [y/N] " ans || true
if [[ "$ans" =~ ^[Yy] ]]; then
  rm -rf "$HOME/.config/AirPodsTrayApp" "$HOME/.local/state/librepods"
  echo "  removed ~/.config/AirPodsTrayApp and ~/.local/state/librepods"
else
  echo "  kept ~/.config/AirPodsTrayApp and ~/.local/state/librepods"
fi

echo "[cachypods] Done. Note: remove the Cachypods block from MacBar.qml if you added it."

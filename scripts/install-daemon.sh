#!/usr/bin/env bash
# Build and install the bundled librepods daemon for CachyOS / Arch Linux.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
DAEMON="$ROOT/daemon"
BUILD="$DAEMON/build"
PREFIX="${HOME}/.local"

if [[ $EUID -eq 0 ]]; then
  echo "Run this installer as your desktop user, without sudo." >&2
  exit 1
fi

if [[ ! -f "$DAEMON/CMakeLists.txt" ]]; then
  echo "Missing daemon/CMakeLists.txt." >&2
  exit 1
fi

DEPS=(cmake ninja pkgconf openssl libpulse qt6-base qt6-connectivity qt6-declarative qt6-tools bluez bluez-utils)
MISSING=()
for pkg in "${DEPS[@]}"; do
  if ! pacman -Qi "$pkg" >/dev/null 2>&1; then
    MISSING+=("$pkg")
  fi
done

if (( ${#MISSING[@]} > 0 )); then
  echo "[cachypods] Installing missing packages: ${MISSING[*]}"
  sudo pacman -S --needed --noconfirm "${MISSING[@]}"
fi

cmake -S "$DAEMON" -B "$BUILD" -G Ninja -DBUILD_TESTING=OFF
cmake --build "$BUILD"
cmake --install "$BUILD" --prefix "$PREFIX"

systemctl --user daemon-reload
systemctl --user enable --now librepods.service
if systemctl --user is-active --quiet librepods.service; then
  echo "[cachypods] librepods.service is active."
else
  echo "[cachypods] librepods.service failed to start:" >&2
  journalctl --user -u librepods.service --no-pager -n 40 >&2 || true
  exit 1
fi

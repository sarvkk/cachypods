# cachypods — AirPods for CachyOS (Liquid Glass)

A CachyOS + Hyprland + Quickshell port of [sarvkk/ubupods](https://github.com/sarvkk/ubupods) (and upstream [thisisgm/omarchy-pods](https://github.com/thisisgm/omarchy-pods) / [kavishdevar/librepods](https://github.com/kavishdevar/librepods)).

Instead of Ubuntu's GTK AppIndicator tray, `cachypods` ships a **native Liquid Glass Quickshell panel** that plugs directly into your `liquid-glass` theme (`Material3`, `Glass`, `ChromeEdge`, live screen refraction, droplet light, compositor blur, and automatic dark/light + preset switching).

## Features

- **Per-pod & case battery** with animated meters, charging badges, in-ear state, case lid state, and model-matched AirPods artwork (`AirPods`, `AirPods 3`, `AirPods 4`, `AirPods Pro`, `AirPods Pro 2/3`, `AirPods Max`).
- **Hardware-accurate listening modes** (`Off`, `Transparency`, `Adaptive`, `Noise Cancellation`) with a gliding liquid-glass pill selector.
- **Adaptive noise level** slider + quick presets (`0%`–`100%`) while in Adaptive mode.
- **Conversation Awareness** and **One-Bud ANC** toggles (only shown when supported by the connected model).
- **Ear detection** segmented selector (`One out`, `Both out`, `Off`).
- **MacBar integration** with battery readout in the menu bar, auto-hide when disconnected, right-click to cycle listening mode, and IPC control (`cachypods-ctl toggle | open | close | cycle`).
- **No GTK tray needed** — runs entirely inside your existing `qs -c liquid-glass` session.

## Requirements

- CachyOS / Arch Linux with Hyprland and the `liquid-glass` Quickshell config (`~/.config/quickshell/liquid-glass`).
- Build dependencies installed automatically by `setup.sh` via `pacman`:
  `cmake ninja pkgconf openssl libpulse qt6-base qt6-connectivity qt6-declarative qt6-tools bluez bluez-utils`

## Install

```bash
./setup.sh
```

This builds and installs the bundled `librepods` daemon to `~/.local/bin`, enables `librepods.service`, links `qml/` into `~/.config/quickshell/liquid-glass/pods`, and installs `cachypods-ctl` to `~/.local/bin`.

### `MacBar.qml` Integration

Add the following to `~/.config/quickshell/liquid-glass/bar/MacBar.qml` (inside your `liquid-glass` shell config):

1. Import the module at the top:
   ```qml
   import "../pods"
   ```
2. Add panel state alongside `ccOpen` / `statusShow`:
   ```qml
   readonly property bool podsOpen: panel === "pods"
   property real podsShow: podsOpen ? 1 : 0
   Behavior on podsShow { PopupMotion {} }
   ```
3. Inside `onPanelChanged`, add:
   ```qml
   if (panel === "pods") PodsService.refresh()
   ```
4. Add an `IpcHandler` for `cachypods-ctl`:
   ```qml
   IpcHandler {
       target: "pods"
       function toggle(): void {
           if (podsItem.visible) mac.toggleAt("pods", podsItem)
           else {
               mac.menuX = mac.screen ? mac.screen.width - 360 : 0
               mac.toggle("pods")
           }
       }
       function open(): void { if (!mac.podsOpen) toggle() }
       function close(): void { if (mac.podsOpen) mac.panel = "" }
       function cycle(): void { PodsService.cycleNoiseMode() }
   }
   ```
5. Add the bar item in `clockRow` (left-click opens, right-click cycles listening mode):
   ```qml
   StatusItem {
       id: podsItem
       visible: PodsService.showBarItem || mac.podsOpen
       iconName: "headphones"
       label: PodsService.barLabel
       open: mac.podsOpen
       onTapped: mac.toggleAt("pods", podsItem)

       TapHandler {
           acceptedButtons: Qt.RightButton
           onTapped: PodsService.cycleNoiseMode()
       }
   }
   ```
6. In the `popup` `PanelWindow`, include `|| mac.podsShow > 0.01` in `visible` and add `CachypodsPanel` alongside `StatusMenu`:
   ```qml
   CachypodsPanel {
       id: podsPanel
       visible: mac.podsShow > 0.01
       enabled: mac.podsOpen
       x: Math.max(10, Math.min(mac.menuX - (width - 30) / 2, popupArea.width - width - 10))
       y: bar.implicitHeight + 6
       screen: mac.screen
       show: mac.podsShow
       opacity: mac.podsShow
       transform: Scale {
           origin.x: Math.max(0, Math.min(podsPanel.width, mac.menuX + 14 - podsPanel.x))
           origin.y: 0
           xScale: 0.94 + 0.06 * mac.podsShow
           yScale: xScale
       }
       onDismiss: mac.panel = ""
   }
   ```
7. Optional: if your Sound button shows a duplicate Bluetooth icon while AirPods are connected, bind `soundItem.iconName` to:
   ```qml
   iconName: AudioService.muted ? "volume_off"
       : AudioService.volume > 0.5 ? "volume_up" : "volume_down"
   ```

## CLI

```bash
cachypods-ctl check          # Verify daemon, socket, service, and Quickshell integration
cachypods-ctl status         # Pretty-print ~/.local/state/librepods/status.json
cachypods-ctl toggle         # Toggle the AirPods Liquid Glass panel in MacBar
cachypods-ctl cycle          # Cycle listening mode
cachypods-ctl noise:anc      # Any librepods-ctl verb is forwarded
cachypods-ctl logs           # Follow librepods.service journal logs
```

## Tests

```bash
node tests/test_model.js
```

## Credits & License

- `daemon/` is a modified copy of [kavishdevar/librepods](https://github.com/kavishdevar/librepods) (GPL-3.0; see `daemon/UPSTREAM.md` and `daemon/LICENSE`).
- Port and Liquid Glass UI in `qml/`, `scripts/`, `tests/`, `setup.sh`, and `uninstall.sh` are MIT (see `LICENSE`).

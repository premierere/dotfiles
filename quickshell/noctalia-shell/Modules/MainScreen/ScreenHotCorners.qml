import QtQuick
import Quickshell.Io
import qs.Services.UI

/**
 * Configures bottom screen hot corners:
 * - Bottom-right: toggles empty desktop peek (Mod+D parity)
 * - Bottom-left: toggles the application launcher (Mod+Space parity)
 */
Item {
  id: root

  Process {
    id: desktopToggleProc
    command: [(Quickshell.env("HOME") || "") + "/.local/bin/niri-toggle-desktop"]
    running: false
  }

  ScreenHotCorner {
    corner: "bottom_right"
    layerNamespace: "noctalia-desktop-peek"
    busy: desktopToggleProc.running
    onActivated: desktopToggleProc.running = true
  }

  ScreenHotCorner {
    corner: "bottom_left"
    layerNamespace: "noctalia-launcher-corner"
    onActivated: targetScreen => PanelService.toggleLauncher(targetScreen)
  }
}

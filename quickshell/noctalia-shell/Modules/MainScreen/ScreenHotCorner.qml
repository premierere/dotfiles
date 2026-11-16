import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Commons

/**
 * Reusable screen-corner trigger zone across all screens.
 * Invokes `activated(screen)` after hovering for `dwellMs` or on click,
 * with a `cooldownMs` guard against boundary jitter.
 */
Variants {
  id: root
  model: Quickshell.screens

  property string corner: "bottom_right"
  property string layerNamespace: "noctalia-hot-corner"
  property int cornerWidth: 10
  property int cornerHeight: 16
  property int dwellMs: 150
  property int cooldownMs: 400
  property bool busy: false

  signal activated(var screen)

  readonly property bool anchorTop: corner.startsWith("top_")
  readonly property bool anchorBottom: corner.startsWith("bottom_")
  readonly property bool anchorLeft: corner.endsWith("_left")
  readonly property bool anchorRight: corner.endsWith("_right")

  PanelWindow {
    id: cornerWindow
    required property var modelData

    screen: modelData
    visible: true
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore

    WlrLayershell.namespace: root.layerNamespace + "-" + (screen?.name || "default")
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    // Bottom floating bar uses marginHorizontal: 12, so a 10x16 corner zone
    // stays inside the side gaps without overlapping bar widgets or left dock peek.
    anchors {
      top: root.anchorTop
      bottom: root.anchorBottom
      left: root.anchorLeft
      right: root.anchorRight
    }

    margins {
      top: 0
      bottom: 0
      left: 0
      right: 0
    }

    implicitWidth: root.cornerWidth
    implicitHeight: root.cornerHeight

    property bool triggeredWhileHovered: false
    property double lastTriggeredAt: 0

    function tryActivate() {
      const now = Date.now();
      if (root.busy || (now - lastTriggeredAt) < root.cooldownMs) {
        return;
      }
      lastTriggeredAt = now;
      triggeredWhileHovered = true;
      root.activated(cornerWindow.modelData);
    }

    Timer {
      id: dwellTimer
      interval: root.dwellMs
      repeat: false
      onTriggered: {
        if (hoverArea.containsMouse && !cornerWindow.triggeredWhileHovered) {
          cornerWindow.tryActivate();
        }
      }
    }

    Rectangle {
      id: indicator
      anchors.top: root.anchorTop ? parent.top : undefined
      anchors.bottom: root.anchorBottom ? parent.bottom : undefined
      anchors.left: root.anchorLeft ? parent.left : undefined
      anchors.right: root.anchorRight ? parent.right : undefined
      anchors.margins: 2
      width: 4
      height: cornerWindow.triggeredWhileHovered ? 12 : (hoverArea.containsMouse ? 10 : 4)
      radius: 2
      color: Color.mPrimary
      opacity: cornerWindow.triggeredWhileHovered ? 0.9 : (hoverArea.containsMouse ? 0.6 : 0.0)

      Behavior on height {
        NumberAnimation {
          duration: 120
          easing.type: Easing.OutCubic
        }
      }

      Behavior on opacity {
        NumberAnimation {
          duration: 120
        }
      }
    }

    MouseArea {
      id: hoverArea
      anchors.fill: parent
      hoverEnabled: true
      acceptedButtons: Qt.LeftButton

      onEntered: {
        cornerWindow.triggeredWhileHovered = false;
        dwellTimer.restart();
      }

      onExited: {
        dwellTimer.stop();
        cornerWindow.triggeredWhileHovered = false;
      }

      onClicked: {
        dwellTimer.stop();
        if (!cornerWindow.triggeredWhileHovered) {
          cornerWindow.tryActivate();
        }
      }
    }
  }
}

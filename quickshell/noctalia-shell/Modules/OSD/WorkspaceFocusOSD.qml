import QtQuick 6.11
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import qs.Commons
import qs.Services.Compositor
import qs.Widgets

Variants {
  id: root

  model: Quickshell.screens

  delegate: PanelWindow {
    id: panelWindow

    required property ShellScreen modelData
    screen: modelData

    anchors.top: true
    margins.top: 18

    visible: pill.opacity > 0.01

    implicitWidth: pill.implicitWidth + 24
    implicitHeight: pill.implicitHeight + 20
    color: "transparent"

    WlrLayershell.namespace: "workspace-focus-osd-" + (screen ? screen.name : "default")
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    WlrLayershell.exclusionMode: ExclusionMode.Ignore

    mask: Region {}

    // State tracking
    property int lastWorkspaceIdx: -1
    property int lastWindowId: -1
    property real lastWorkspaceSwitchTime: 0
    property bool ready: false

    property bool isApp: false
    property string displayAppIcon: ""
    property string displayNIcon: "device-desktop"
    property string displayText: ""

    Timer {
      id: startTimer
      interval: 1000
      running: true
      onTriggered: {
        var ws = CompositorService.getCurrentWorkspace();
        if (ws) {
          panelWindow.lastWorkspaceIdx = ws.idx !== undefined ? ws.idx : ws.id;
        }
        var win = CompositorService.getFocusedWindow();
        if (win) {
          panelWindow.lastWindowId = win.id;
        }
        panelWindow.ready = true;
      }
    }

    Connections {
      target: CompositorService

      function onWorkspaceChanged() {
        if (!panelWindow.ready)
          return;

        var ws = CompositorService.getCurrentWorkspace();
        if (!ws)
          return;

        var currentIdx = ws.idx !== undefined ? ws.idx : ws.id;
        if (panelWindow.lastWorkspaceIdx !== -1 && panelWindow.lastWorkspaceIdx !== currentIdx) {
          panelWindow.lastWorkspaceSwitchTime = Date.now();
          panelWindow.lastWorkspaceIdx = currentIdx;

          var wsName = (ws.name && ws.name.trim() !== "") ? ws.name : ("Workspace " + currentIdx);
          panelWindow.isApp = false;
          panelWindow.displayAppIcon = "";
          panelWindow.displayNIcon = "device-desktop";
          panelWindow.displayText = wsName;
          panelWindow.trigger();
        }
      }

      function onActiveWindowChanged() {
        if (!panelWindow.ready)
          return;

        // Skip window focus notification right after switching workspace
        if (Date.now() - panelWindow.lastWorkspaceSwitchTime < 450) {
          var w = CompositorService.getFocusedWindow();
          if (w) {
            panelWindow.lastWindowId = w.id;
          }
          return;
        }

        var win = CompositorService.getFocusedWindow();
        if (!win)
          return;

        if (panelWindow.lastWindowId !== -1 && panelWindow.lastWindowId !== win.id) {
          panelWindow.lastWindowId = win.id;
          var name = panelWindow.formatAppName(win.appId, win.title);
          var icon = panelWindow.getAppIcon(win.appId);
          if (name && name.trim() !== "") {
            panelWindow.isApp = true;
            panelWindow.displayAppIcon = icon;
            panelWindow.displayNIcon = "app-window";
            panelWindow.displayText = name;
            panelWindow.trigger();
          }
        } else {
          panelWindow.lastWindowId = win.id;
        }
      }
    }

    function formatAppName(appId, title) {
      if (!appId && !title)
        return "";
      var raw = (appId || "").split(".").pop() || title || "";
      var lower = raw.toLowerCase();
      if (lower === "ghostty")
        return "Ghostty";
      if (lower === "kitty")
        return "Kitty";
      if (lower === "alacritty")
        return "Alacritty";
      if (lower === "google-chrome")
        return "Google Chrome";
      if (lower === "discord")
        return "Discord";
      if (lower === "materialgram")
        return "Materialgram";
      return raw.charAt(0).toUpperCase() + raw.slice(1);
    }

    function getAppIcon(appId) {
      if (!appId)
        return "";
      try {
        var idStr = String(appId).toLowerCase();
        var iconPath = ThemeIcons.iconForAppId(idStr);
        if (iconPath && iconPath !== "") {
          return iconPath;
        }
      } catch (e) {
        Logger.w("WorkspaceFocusOSD", "Error getting app icon for", appId, ":", e);
      }
      return "";
    }

    function trigger() {
      hideTimer.stop();
      hideAnim.stop();
      showAnim.restart();
      hideTimer.restart();
    }

    Timer {
      id: hideTimer
      interval: 1300
      onTriggered: {
        hideAnim.restart();
      }
    }

    ParallelAnimation {
      id: showAnim
      NumberAnimation {
        target: pill
        property: "opacity"
        to: 1.0
        duration: Style.animationFast
        easing.type: Easing.OutCubic
      }
      NumberAnimation {
        target: pill
        property: "yOffset"
        from: -10
        to: 0
        duration: Style.animationFast
        easing.type: Easing.OutCubic
      }
    }

    ParallelAnimation {
      id: hideAnim
      NumberAnimation {
        target: pill
        property: "opacity"
        to: 0.0
        duration: Style.animationNormal
        easing.type: Easing.InCubic
      }
      NumberAnimation {
        target: pill
        property: "yOffset"
        to: -10
        duration: Style.animationNormal
        easing.type: Easing.InCubic
      }
    }

    // Pill Capsule
    Rectangle {
      id: pill
      anchors.horizontalCenter: parent.horizontalCenter
      y: 10 + yOffset
      property real yOffset: -10
      opacity: 0.0

      implicitWidth: contentRow.implicitWidth + 24
      implicitHeight: Math.max(28, contentRow.implicitHeight + 10)
      radius: height / 2

      color: Qt.alpha(Color.mSurface, 0.90)
      border.color: Qt.alpha(Color.mOutline, 0.3)
      border.width: 1

      RowLayout {
        id: contentRow
        anchors.centerIn: parent
        spacing: 7

        // Real application icon (from desktop theme, matching ActiveWindow on bar)
        Item {
          visible: panelWindow.isApp && panelWindow.displayAppIcon !== ""
          Layout.preferredWidth: 15
          Layout.preferredHeight: 15
          Layout.alignment: Qt.AlignVCenter

          IconImage {
            anchors.fill: parent
            source: panelWindow.displayAppIcon
            asynchronous: true
            smooth: true
          }
        }

        // Tabler / Vector icon (for workspace or when no app icon exists)
        NIcon {
          visible: !panelWindow.isApp || panelWindow.displayAppIcon === ""
          icon: panelWindow.displayNIcon
          pointSize: 11
          applyUiScale: false
          color: Color.mPrimary
          Layout.alignment: Qt.AlignVCenter
        }

        NText {
          text: panelWindow.displayText
          pointSize: 10
          family: "Google Sans Flex"
          font.weight: Style.fontWeightMedium
          applyUiScale: false
          color: Color.mOnSurface
          Layout.alignment: Qt.AlignVCenter
        }
      }
    }
  }
}

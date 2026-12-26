import QtQuick 6.11
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import qs.Commons
import qs.Services.Compositor
import qs.Services.UI
import qs.Widgets

Variants {
  id: root

  model: Quickshell.screens

  delegate: PanelWindow {
    id: switcherWindow

    required property ShellScreen modelData
    screen: modelData

    readonly property string screenName: modelData ? modelData.name : ""
    readonly property bool isPrimaryScreen: Quickshell.screens.length > 0 && modelData === Quickshell.screens[0]
    readonly property bool showOnThisScreen: {
      if (!WindowSwitcherService.active || !screenName)
        return false;
      const targetWin = WindowSwitcherService.selectedWindow || (WindowSwitcherService.windows.length > 0 ? WindowSwitcherService.windows[0] : null);
      if (targetWin && targetWin.output)
        return targetWin.output === screenName;
      return isPrimaryScreen;
    }

    visible: showOnThisScreen
    color: "transparent"

    property bool animateTransitions: false

    Timer {
      id: animEnableTimer
      interval: 25
      repeat: false
      onTriggered: {
        if (switcherWindow.visible)
          switcherWindow.animateTransitions = true;
      }
    }

    onVisibleChanged: {
      if (visible) {
        animateTransitions = false;
        keyCatcher.forceActiveFocus();
        animEnableTimer.restart();
      } else {
        animEnableTimer.stop();
        animateTransitions = false;
      }
    }

    WlrLayershell.namespace: "noctalia-window-switcher"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.exclusionMode: ExclusionMode.Ignore
    WlrLayershell.keyboardFocus: showOnThisScreen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    anchors {
      top: true
      bottom: true
      left: true
      right: true
    }

    readonly property int focusedCardWidth: 576
    readonly property int focusedCardHeight: 352
    readonly property int otherCardWidth: 432
    readonly property int otherCardHeight: 264
    readonly property int cardSpacing: 20
    readonly property int rowHeight: 368

    function getAppIcon(appId) {
      if (!appId)
        return "";
      try {
        return ThemeIcons.iconForAppId(String(appId).toLowerCase()) || "";
      } catch (e) {
        return "";
      }
    }

    function getCleanName(appId, title) {
      const raw = (appId || "").split(".").pop() || title || "Window";
      const lower = raw.toLowerCase();
      if (lower === "ghostty")
        return "Ghostty";
      if (lower === "kitty")
        return "Kitty";
      if (lower === "alacritty")
        return "Alacritty";
      if (lower === "google-chrome")
        return "Google Chrome";
      return raw.charAt(0).toUpperCase() + raw.slice(1);
    }

    Item {
      id: keyCatcher
      anchors.fill: parent
      focus: switcherWindow.visible

      Keys.onPressed: event => {
        if (event.key === Qt.Key_Tab) {
          if (event.modifiers & Qt.MetaModifier)
            WindowSwitcherService.stepWorkspace((event.modifiers & Qt.ShiftModifier) ? -1 : 1);
          else
            WindowSwitcherService.step((event.modifiers & Qt.ShiftModifier) ? -1 : 1);
          event.accepted = true;
        } else if (event.key === Qt.Key_Backtab) {
          if (event.modifiers & Qt.MetaModifier)
            WindowSwitcherService.stepWorkspace(-1);
          else
            WindowSwitcherService.step(-1);
          event.accepted = true;
        } else if (event.key === Qt.Key_Right) {
          WindowSwitcherService.step(1);
          event.accepted = true;
        } else if (event.key === Qt.Key_Left) {
          WindowSwitcherService.step(-1);
          event.accepted = true;
        } else if (event.key === Qt.Key_Down) {
          WindowSwitcherService.stepWorkspace(1);
          event.accepted = true;
        } else if (event.key === Qt.Key_Up) {
          WindowSwitcherService.stepWorkspace(-1);
          event.accepted = true;
        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
          WindowSwitcherService.confirm();
          event.accepted = true;
        } else if (event.key === Qt.Key_Escape) {
          WindowSwitcherService.cancel();
          event.accepted = true;
        }
      }

      Keys.onReleased: event => {
        if (event.key === Qt.Key_Alt || event.key === Qt.Key_AltGr || event.key === Qt.Key_Meta || event.key === Qt.Key_Super_L || event.key === Qt.Key_Super_R) {
          WindowSwitcherService.confirm();
          event.accepted = true;
        }
      }

      // Dimming backdrop inside transparent PanelWindow (keeps MangoWM clients visible)
      Rectangle {
        anchors.fill: parent
        color: Qt.alpha(Color.mShadow, 0.62)

        MouseArea {
          anchors.fill: parent
          acceptedButtons: Qt.LeftButton | Qt.RightButton
          onClicked: WindowSwitcherService.cancel()
        }
      }

      // Android TV-style vertical workspace carousel + centered horizontal window preview carousel
      Item {
        id: stage
        anchors.fill: parent

        Repeater {
          model: WindowSwitcherService.workspaceGroups

          delegate: Item {
            id: rowItem

            required property var modelData
            required property int index

            readonly property int rowOffset: index - WindowSwitcherService.activeGroupIndex
            readonly property int absOffset: Math.abs(rowOffset)
            readonly property bool isActiveRow: rowOffset === 0
            readonly property int activeCardIdx: isActiveRow ? WindowSwitcherService.activeIndexInGroup : 0

            width: stage.width
            height: switcherWindow.rowHeight

            // Active row sits in the vertical center; inactive rows shrink and slide above/below
            y: {
              const centerY = (stage.height - height) / 2;
              if (rowOffset === 0)
                return centerY;
              const step1 = 300;
              const stepN = 186;
              if (rowOffset < 0)
                return centerY - step1 - (absOffset - 1) * stepN;
              return centerY + step1 + (absOffset - 1) * stepN;
            }

            scale: isActiveRow ? 1.0 : (absOffset === 1 ? 0.72 : 0.54)
            opacity: isActiveRow ? 1.0 : (absOffset === 1 ? 0.80 : (absOffset === 2 ? 0.36 : 0.0))
            visible: opacity > 0.01
            z: isActiveRow ? 10 : (5 - absOffset)

            Behavior on y {
              enabled: switcherWindow.animateTransitions
              NumberAnimation {
                duration: 110
                easing.type: Easing.OutCubic
              }
            }
            Behavior on scale {
              enabled: switcherWindow.animateTransitions
              NumberAnimation {
                duration: 110
                easing.type: Easing.OutCubic
              }
            }
            Behavior on opacity {
              enabled: switcherWindow.animateTransitions
              NumberAnimation {
                duration: 80
                easing.type: Easing.OutCubic
              }
            }

            readonly property real stripWidth: {
              const n = modelData.windows.length;
              if (n <= 0)
                return 0;
              if (rowItem.isActiveRow)
                return switcherWindow.focusedCardWidth + (n - 1) * switcherWindow.otherCardWidth + (n - 1) * switcherWindow.cardSpacing;
              return n * switcherWindow.otherCardWidth + (n - 1) * switcherWindow.cardSpacing;
            }

            // Workspace number badge to the left of the row strip
            Rectangle {
              width: 42
              height: 42
              radius: 21
              anchors.verticalCenter: cardStrip.verticalCenter
              anchors.right: cardStrip.left
              anchors.rightMargin: 22
              color: rowItem.isActiveRow ? Color.mPrimary : Qt.alpha(Color.mSurfaceVariant, 0.90)
              border.width: 1
              border.color: rowItem.isActiveRow ? Color.mPrimary : Qt.alpha(Color.mOutline, 0.45)

              NText {
                anchors.centerIn: parent
                text: String(rowItem.modelData.tagIdx)
                pointSize: 13
                family: "Google Sans Flex"
                font.weight: Style.fontWeightBold
                applyUiScale: false
                color: rowItem.isActiveRow ? Color.mOnPrimary : Color.mOnSurfaceVariant
              }
            }

            // Horizontal slide strip: focused preview (2x) is centered, other previews are 1.5x
            Row {
              id: cardStrip
              height: rowItem.isActiveRow ? switcherWindow.focusedCardHeight : switcherWindow.otherCardHeight
              anchors.verticalCenter: parent.verticalCenter
              spacing: switcherWindow.cardSpacing

              x: {
                if (rowItem.isActiveRow) {
                  return (rowItem.width / 2) - (rowItem.activeCardIdx * (switcherWindow.otherCardWidth + switcherWindow.cardSpacing) + switcherWindow.focusedCardWidth / 2);
                }
                return (rowItem.width - rowItem.stripWidth) / 2;
              }

              Behavior on x {
                enabled: switcherWindow.animateTransitions
                NumberAnimation {
                  duration: 110
                  easing.type: Easing.OutCubic
                }
              }

              Repeater {
                model: rowItem.modelData.windows

                delegate: Rectangle {
                  id: card

                  required property var modelData
                  required property int index

                  readonly property bool isSelected: rowItem.isActiveRow && (index === rowItem.activeCardIdx)
                  readonly property string iconSource: switcherWindow.getAppIcon(modelData.appId)
                  readonly property string previewUrl: WindowSwitcherService.getPreviewUrl(modelData)

                  anchors.verticalCenter: parent.verticalCenter
                  width: isSelected ? switcherWindow.focusedCardWidth : switcherWindow.otherCardWidth
                  height: isSelected ? switcherWindow.focusedCardHeight : switcherWindow.otherCardHeight
                  radius: 10
                  clip: true
                  z: isSelected ? 5 : 1

                  color: Qt.alpha(Color.mSurface, 0.94)
                  border.width: isSelected ? 3 : 1
                  border.color: isSelected
                                ? (modelData.isUrgent ? Color.mError : Color.mPrimary)
                                : Qt.alpha(Color.mOutline, 0.35)

                  Behavior on width {
                    enabled: switcherWindow.animateTransitions
                    NumberAnimation {
                      duration: 100
                      easing.type: Easing.OutCubic
                    }
                  }
                  Behavior on height {
                    enabled: switcherWindow.animateTransitions
                    NumberAnimation {
                      duration: 100
                      easing.type: Easing.OutCubic
                    }
                  }
                  Behavior on border.color {
                    enabled: switcherWindow.animateTransitions
                    ColorAnimation {
                      duration: 80
                    }
                  }

                  // Live window thumbnail area (top) + compact footer bar (bottom)
                  Item {
                    id: previewContainer
                    anchors.top: parent.top
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: footerBar.top
                    anchors.margins: card.isSelected ? 3 : 1
                    anchors.bottomMargin: 0
                    clip: true

                    Rectangle {
                      anchors.fill: parent
                      color: Qt.alpha(Color.mSurfaceVariant, 0.55)
                    }

                    // Direct Image (no offscreen ShaderEffect pass) for fast first-frame rendering
                    Image {
                      id: livePreview
                      anchors.fill: parent
                      anchors.margins: 4
                      source: card.previewUrl
                      fillMode: Image.PreserveAspectFit
                      asynchronous: true
                      mipmap: true
                      smooth: true
                      cache: true
                      visible: card.previewUrl !== "" && status === Image.Ready
                    }

                    // Fallback app icon shown briefly until preview BMP finishes capturing/loading
                    Item {
                      anchors.fill: parent
                      visible: !card.previewUrl || livePreview.status !== Image.Ready

                      IconImage {
                        width: 44
                        height: 44
                        anchors.centerIn: parent
                        visible: card.iconSource !== ""
                        source: card.iconSource
                        asynchronous: true
                        smooth: true
                      }

                      NIcon {
                        anchors.centerIn: parent
                        visible: card.iconSource === ""
                        icon: "app-window"
                        pointSize: 30
                        applyUiScale: false
                        color: card.isSelected ? Color.mPrimary : Color.mOnSurfaceVariant
                      }
                    }
                  }

                  // Compact footer label with icon, window title, and workspace pill
                  Rectangle {
                    id: footerBar
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    anchors.leftMargin: card.isSelected ? 3 : 1
                    anchors.rightMargin: card.isSelected ? 3 : 1
                    anchors.bottomMargin: card.isSelected ? 3 : 1
                    height: 36
                    color: card.isSelected ? Qt.alpha(Color.mSurfaceVariant, 0.96) : Qt.alpha(Color.mSurface, 0.92)

                    RowLayout {
                      anchors.fill: parent
                      anchors.leftMargin: 10
                      anchors.rightMargin: 10
                      spacing: 8

                      Item {
                        Layout.preferredWidth: 18
                        Layout.preferredHeight: 18
                        Layout.alignment: Qt.AlignVCenter

                        IconImage {
                          anchors.fill: parent
                          visible: card.iconSource !== ""
                          source: card.iconSource
                          asynchronous: true
                          smooth: true
                        }

                        NIcon {
                          anchors.centerIn: parent
                          visible: card.iconSource === ""
                          icon: "app-window"
                          pointSize: 13
                          applyUiScale: false
                          color: card.isSelected ? Color.mPrimary : Color.mOnSurfaceVariant
                        }
                      }

                      NText {
                        Layout.fillWidth: true
                        text: card.modelData.title || switcherWindow.getCleanName(card.modelData.appId, "")
                        pointSize: card.isSelected ? 10.5 : 9.5
                        family: "Google Sans Flex"
                        font.weight: card.isSelected ? Style.fontWeightSemiBold : Style.fontWeightMedium
                        elide: Text.ElideRight
                        applyUiScale: false
                        color: card.isSelected ? Color.mOnSurface : Color.mOnSurfaceVariant
                      }
                    }
                  }

                  MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: WindowSwitcherService.selectFlatIndex(card.modelData.flatIndex)
                  }
                }
              }
            }
          }
        }
      }
    }
  }
}

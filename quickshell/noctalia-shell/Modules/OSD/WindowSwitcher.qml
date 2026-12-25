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

    onVisibleChanged: {
      if (visible) {
        keyCatcher.forceActiveFocus();
      }
    }

    WlrLayershell.namespace: "noctalia-window-switcher-" + (screenName || "default")
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.exclusionMode: ExclusionMode.Ignore
    WlrLayershell.keyboardFocus: showOnThisScreen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    anchors {
      top: true
      bottom: true
      left: true
      right: true
    }

    readonly property int cardWidth: 244
    readonly property int cardHeight: 138
    readonly property int cardSpacing: 14
    readonly property int rowHeight: 152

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
          WindowSwitcherService.step((event.modifiers & Qt.ShiftModifier) ? -1 : 1);
          event.accepted = true;
        } else if (event.key === Qt.Key_Backtab) {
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
        if (event.key === Qt.Key_Alt || event.key === Qt.Key_AltGr || event.key === Qt.Key_Meta) {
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

      // Android TV-style vertical workspace carousel + centered horizontal window carousel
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
              const step1 = 158;
              const stepN = 112;
              if (rowOffset < 0)
                return centerY - step1 - (absOffset - 1) * stepN;
              return centerY + step1 + (absOffset - 1) * stepN;
            }

            scale: isActiveRow ? 1.0 : (absOffset === 1 ? 0.72 : 0.54)
            opacity: isActiveRow ? 1.0 : (absOffset === 1 ? 0.78 : (absOffset === 2 ? 0.30 : 0.0))
            visible: opacity > 0.01
            z: isActiveRow ? 10 : (5 - absOffset)

            Behavior on y {
              NumberAnimation {
                duration: 240
                easing.type: Easing.OutCubic
              }
            }
            Behavior on scale {
              NumberAnimation {
                duration: 240
                easing.type: Easing.OutCubic
              }
            }
            Behavior on opacity {
              NumberAnimation {
                duration: 200
                easing.type: Easing.OutCubic
              }
            }

            readonly property real stripWidth: {
              const n = modelData.windows.length;
              return n > 0 ? (n * switcherWindow.cardWidth + (n - 1) * switcherWindow.cardSpacing) : 0;
            }

            // Workspace number pill just to the left of the strip (like 1, 2, 3 in the sketch)
            Rectangle {
              width: 36
              height: 36
              radius: 18
              anchors.verticalCenter: cardStrip.verticalCenter
              anchors.right: cardStrip.left
              anchors.rightMargin: 18
              color: rowItem.isActiveRow ? Color.mPrimary : Qt.alpha(Color.mSurfaceVariant, 0.88)
              border.width: 1
              border.color: rowItem.isActiveRow ? Color.mPrimary : Qt.alpha(Color.mOutline, 0.45)

              NText {
                anchors.centerIn: parent
                text: String(rowItem.modelData.tagIdx)
                pointSize: 11
                family: "Google Sans Flex"
                font.weight: Style.fontWeightBold
                applyUiScale: false
                color: rowItem.isActiveRow ? Color.mOnPrimary : Color.mOnSurfaceVariant
              }
            }

            // Horizontal slide strip: active card in the active row is always centered horizontally
            Row {
              id: cardStrip
              height: switcherWindow.cardHeight
              anchors.verticalCenter: parent.verticalCenter
              spacing: switcherWindow.cardSpacing

              x: {
                if (rowItem.isActiveRow) {
                  return (rowItem.width / 2) - (rowItem.activeCardIdx * (switcherWindow.cardWidth + switcherWindow.cardSpacing) + switcherWindow.cardWidth / 2);
                }
                return (rowItem.width - rowItem.stripWidth) / 2;
              }

              Behavior on x {
                NumberAnimation {
                  duration: 220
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

                  width: switcherWindow.cardWidth
                  height: switcherWindow.cardHeight
                  radius: Style.radiusL
                  scale: isSelected ? 1.06 : 0.98
                  z: isSelected ? 5 : 1

                  color: isSelected
                         ? Qt.alpha(Color.mSurface, 0.96)
                         : Qt.alpha(Color.mSurfaceVariant, 0.92)
                  border.width: isSelected ? 2.5 : 1
                  border.color: isSelected
                                ? (modelData.isUrgent ? Color.mError : Color.mPrimary)
                                : Qt.alpha(Color.mOutline, 0.30)

                  Behavior on scale {
                    NumberAnimation {
                      duration: 180
                      easing.type: Easing.OutCubic
                    }
                  }
                  Behavior on border.color {
                    ColorAnimation {
                      duration: 140
                    }
                  }

                  // Subtle active glow accent bar at bottom of selected card
                  Rectangle {
                    visible: card.isSelected
                    anchors.bottom: parent.bottom
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.bottomMargin: 6
                    width: 48
                    height: 3
                    radius: 2
                    color: card.modelData.isUrgent ? Color.mError : Color.mPrimary
                  }

                  ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 14
                    spacing: 10

                    RowLayout {
                      Layout.fillWidth: true
                      spacing: 10

                      Item {
                        Layout.preferredWidth: 34
                        Layout.preferredHeight: 34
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
                          pointSize: 22
                          applyUiScale: false
                          color: card.isSelected ? Color.mPrimary : Color.mOnSurfaceVariant
                        }
                      }

                      ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 1

                        NText {
                          Layout.fillWidth: true
                          text: switcherWindow.getCleanName(card.modelData.appId, card.modelData.title)
                          pointSize: 11
                          family: "Google Sans Flex"
                          font.weight: Style.fontWeightSemiBold
                          elide: Text.ElideRight
                          applyUiScale: false
                          color: card.isSelected ? Color.mOnSurface : Color.mOnSurfaceVariant
                        }

                        NText {
                          Layout.fillWidth: true
                          text: "Workspace " + String(card.modelData.tagIdx)
                          pointSize: 8
                          family: "Google Sans Flex"
                          applyUiScale: false
                          color: card.isSelected ? Color.mPrimary : Color.mOutline
                        }
                      }
                    }

                    NText {
                      Layout.fillWidth: true
                      Layout.fillHeight: true
                      text: card.modelData.title || switcherWindow.getCleanName(card.modelData.appId, "")
                      pointSize: 9
                      family: "Google Sans Flex"
                      maximumLineCount: 2
                      wrapMode: Text.WordWrap
                      elide: Text.ElideRight
                      verticalAlignment: Text.AlignTop
                      applyUiScale: false
                      color: card.isSelected ? Color.mOnSurfaceVariant : Qt.alpha(Color.mOnSurfaceVariant, 0.8)
                    }
                  }

                  MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onEntered: WindowSwitcherService.selectedIndex = card.modelData.flatIndex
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

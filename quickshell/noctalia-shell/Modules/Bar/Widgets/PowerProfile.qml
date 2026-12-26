import QtQuick 6.11
import Quickshell
import Quickshell.Services.UPower
import qs.Commons
import qs.Modules.Bar.Extras
import qs.Services.Power
import qs.Services.UI
import qs.Widgets

Item {
  id: root

  property ShellScreen screen

  // Widget properties passed from Bar.qml for per-instance settings
  property string widgetId: ""
  property string section: ""
  property int sectionWidgetIndex: -1
  property int sectionWidgetsCount: 0

  property var widgetMetadata: BarWidgetRegistry.widgetMetadata[widgetId] ?? {}
  readonly property string screenName: screen ? screen.name : ""
  property var widgetSettings: {
    if (section && sectionWidgetIndex >= 0 && screenName) {
      var widgets = Settings.getBarWidgetsForScreen(screenName)[section];
      if (widgets && sectionWidgetIndex < widgets.length) {
        return widgets[sectionWidgetIndex];
      }
    }
    return {};
  }

  readonly property string barPosition: Settings.getBarPositionForScreen(screenName)
  readonly property bool isBarVertical: barPosition === "left" || barPosition === "right"
  readonly property string displayMode: widgetSettings.displayMode !== undefined ? widgetSettings.displayMode : (widgetMetadata.displayMode ?? "alwaysShow")
  readonly property string iconColorKey: widgetSettings.iconColor !== undefined ? widgetSettings.iconColor : widgetMetadata.iconColor
  readonly property string textColorKey: widgetSettings.textColor !== undefined ? widgetSettings.textColor : (widgetMetadata.textColor ?? "none")
  readonly property string currentMode: PowerProfileService.displayMode

  visible: PowerProfileService.available
  implicitWidth: visible ? pill.width : 0
  implicitHeight: visible ? pill.height : 0

  NPopupContextMenu {
    id: contextMenu

    model: [
      {
        "label": PowerProfileService.getModeName("powersaving") + (PowerProfileService.currentMode === "powersaving" ? " ✓" : (PowerProfileService.pendingMode === "powersaving" ? ` (${PowerProfileService.pendingSeconds}s)` : "")),
        "action": "mode-powersaving",
        "icon": "battery-eco"
      },
      {
        "label": PowerProfileService.getModeName("balanced") + (PowerProfileService.currentMode === "balanced" ? " ✓" : (PowerProfileService.pendingMode === "balanced" ? ` (${PowerProfileService.pendingSeconds}s)` : "")),
        "action": "mode-balanced",
        "icon": "balanced"
      },
      {
        "label": PowerProfileService.getModeName("performance") + (PowerProfileService.currentMode === "performance" ? " ✓" : (PowerProfileService.pendingMode === "performance" ? ` (${PowerProfileService.pendingSeconds}s)` : "")),
        "action": "mode-performance",
        "icon": "performance"
      },
      {
        "label": PowerProfileService.getModeName("gamemode") + (PowerProfileService.currentMode === "gamemode" ? " ✓" : (PowerProfileService.pendingMode === "gamemode" ? ` (${PowerProfileService.pendingSeconds}s)` : "")),
        "action": "mode-gamemode",
        "icon": "device-gamepad-2"
      },
      {
        "label": I18n.tr("actions.widget-settings"),
        "action": "widget-settings",
        "icon": "settings"
      },
    ]

    onTriggered: action => {
                   contextMenu.close();
                   PanelService.closeContextMenu(screen);

                   if (action === "mode-powersaving") {
                     PowerProfileService.setMode("powersaving");
                   } else if (action === "mode-balanced") {
                     PowerProfileService.setMode("balanced");
                   } else if (action === "mode-performance") {
                     PowerProfileService.setMode("performance");
                   } else if (action === "mode-gamemode") {
                     PowerProfileService.setMode("gamemode");
                   } else if (action === "widget-settings") {
                     BarService.openWidgetSettings(screen, section, sectionWidgetIndex, widgetId, widgetSettings);
                   }
                 }
  }

  BarPill {
    id: pill
    screen: root.screen
    iconPosition: "left"
    oppositeDirection: BarService.getPillDirection(root)
    customBackgroundColor: root.currentMode === "balanced" ? "transparent" : Color.mPrimary
    customIconColor: root.currentMode === "balanced" ? Color.resolveColorKeyOptional(root.iconColorKey) : Color.mOnPrimary
    customTextColor: root.currentMode === "balanced" ? Color.resolveColorKeyOptional(root.textColorKey) : Color.mOnPrimary
    icon: PowerProfileService.getModeIcon(root.currentMode)
    text: PowerProfileService.pendingMode !== ""
          ? `${PowerProfileService.getModeName(PowerProfileService.pendingMode)} (${PowerProfileService.pendingSeconds}s)`
          : PowerProfileService.getModeName(root.currentMode)
    autoHide: false
    forceOpen: !isBarVertical && root.displayMode === "alwaysShow"
    forceClose: isBarVertical || root.displayMode === "alwaysHide" || text === ""
    tooltipText: PowerProfileService.pendingMode !== ""
                 ? I18n.tr("toast.power-profile.switching-countdown", {
                             "mode": PowerProfileService.getModeName(PowerProfileService.pendingMode),
                             "seconds": PowerProfileService.pendingSeconds
                           })
                 : (root.currentMode === "powersaving"
                    ? I18n.tr("tooltips.power-saving-enabled")
                    : I18n.tr("tooltips.power-profile", {
                                "profile": PowerProfileService.getModeName(root.currentMode)
                              }))
    onClicked: PowerProfileService.cycleProfile()
    onWheel: delta => {
               if (delta > 0) {
                 PowerProfileService.cycleProfileReverse();
               } else if (delta < 0) {
                 PowerProfileService.cycleProfile();
               }
             }
    onRightClicked: {
      PanelService.showContextMenu(contextMenu, pill, screen);
    }
  }
}

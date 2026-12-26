import QtQuick 6.11
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.UPower
import qs.Commons
import qs.Services.Power
import qs.Services.UI
import qs.Widgets

NIconButton {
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

  readonly property string iconColorKey: widgetSettings.iconColor !== undefined ? widgetSettings.iconColor : widgetMetadata.iconColor

  baseSize: Style.getCapsuleHeightForScreen(screen?.name)
  applyUiScale: false
  customRadius: Style.radiusL
  colorBg: currentMode === "balanced" ? Style.capsuleColor : Color.mPrimary
  colorFg: currentMode === "balanced" ? Color.resolveColorKey(iconColorKey) : Color.mOnPrimary
  border.color: Style.capsuleBorderColor
  border.width: Style.capsuleBorderWidth

  readonly property string currentMode: PowerProfileService.displayMode

  visible: PowerProfileService.available
  icon: PowerProfileService.getModeIcon(currentMode)
  tooltipText: PowerProfileService.pendingMode !== ""
               ? I18n.tr("toast.power-profile.switching-countdown", {
                           "mode": PowerProfileService.getModeName(PowerProfileService.pendingMode),
                           "seconds": PowerProfileService.pendingSeconds
                         })
               : (currentMode === "powersaving"
                  ? I18n.tr("tooltips.power-saving-enabled")
                  : I18n.tr("tooltips.power-profile", {
                              "profile": PowerProfileService.getModeName(currentMode)
                            }))
  tooltipDirection: BarService.getTooltipDirection(screen?.name)
  handleWheel: true

  onClicked: PowerProfileService.cycleProfile()
  onWheel: angleDelta => {
             if (angleDelta > 0) {
               PowerProfileService.cycleProfileReverse();
             } else if (angleDelta < 0) {
               PowerProfileService.cycleProfile();
             }
           }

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

  onRightClicked: {
    PanelService.showContextMenu(contextMenu, root, screen);
  }
}

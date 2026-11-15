import QtQuick.Layouts
import Quickshell
import Quickshell.Services.UPower
import qs.Commons
import qs.Services.Power
import qs.Widgets

// Performance
NIconButtonHot {
  property ShellScreen screen

  readonly property bool hasPP: PowerProfileService.available
  readonly property string currentMode: PowerProfileService.displayMode

  enabled: hasPP
  icon: PowerProfileService.getModeIcon(currentMode)
  hot: currentMode !== "balanced"
  tooltipText: PowerProfileService.pendingMode !== ""
               ? I18n.tr("toast.power-profile.switching-countdown", {
                           "mode": PowerProfileService.getModeName(PowerProfileService.pendingMode),
                           "seconds": PowerProfileService.pendingSeconds
                         })
               : (currentMode === "powersaving"
                  ? I18n.tr("tooltips.power-saving-enabled")
                  : I18n.tr("control-center.power-profile.tooltip-action"))
  onClicked: PowerProfileService.cycleProfile()
}

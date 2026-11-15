import QtQuick.Layouts
import Quickshell
import qs.Commons
import qs.Services.Power
import qs.Widgets

NIconButtonHot {
  property ShellScreen screen

  icon: PowerProfileService.powerSavingMode ? "battery-eco" : "powersaver"
  tooltipText: I18n.tr("tooltips.power-saving-enabled")
  hot: PowerProfileService.powerSavingMode
  onClicked: PowerProfileService.togglePowerSaving()
}

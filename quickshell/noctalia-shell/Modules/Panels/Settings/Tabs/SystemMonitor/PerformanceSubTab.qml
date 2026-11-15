import QtQuick 6.11
import QtQuick.Controls
import QtQuick.Layouts
import qs.Commons
import qs.Services.Power
import qs.Widgets

ColumnLayout {
  id: root
  spacing: Style.marginL
  Layout.fillWidth: true

  NLabel {
    Layout.fillWidth: true
    label: I18n.tr("panels.system.noctalia-performance-section-label")
    description: I18n.tr("panels.system.noctalia-performance-section-description")
  }

  NComboBox {
    Layout.fillWidth: true
    label: I18n.tr("panels.system.noctalia-performance-active-mode-label")
    description: I18n.tr("panels.system.noctalia-performance-active-mode-description")
    minimumWidth: 220
    model: PowerProfileService.availableModes.map(mode => ({
                                                             "key": mode,
                                                             "name": PowerProfileService.getModeName(mode)
                                                           }))
    currentKey: PowerProfileService.displayMode
    onSelected: key => PowerProfileService.setMode(key)
    defaultValue: "balanced"
  }

  NToggle {
    Layout.fillWidth: true
    label: I18n.tr("panels.system.noctalia-performance-hardware-boost-label")
    description: I18n.tr("panels.system.noctalia-performance-hardware-boost-description")
    checked: Settings.data.noctaliaPerformance.hardwareBoost
    defaultValue: Settings.getDefaultValue("noctaliaPerformance.hardwareBoost")
    onToggled: checked => Settings.data.noctaliaPerformance.hardwareBoost = checked
  }

  NToggle {
    Layout.fillWidth: true
    label: I18n.tr("panels.system.noctalia-performance-disable-wallpaper-label")
    description: I18n.tr("panels.system.noctalia-performance-disable-wallpaper-description")
    checked: !Settings.data.noctaliaPerformance.disableWallpaper
    defaultValue: !Settings.getDefaultValue("noctaliaPerformance.disableWallpaper")
    onToggled: checked => Settings.data.noctaliaPerformance.disableWallpaper = !checked
  }

  NToggle {
    Layout.fillWidth: true
    label: I18n.tr("panels.system.noctalia-performance-disable-desktop-widgets-label")
    description: I18n.tr("panels.system.noctalia-performance-disable-desktop-widgets-description")
    checked: !Settings.data.noctaliaPerformance.disableDesktopWidgets
    defaultValue: !Settings.getDefaultValue("noctaliaPerformance.disableDesktopWidgets")
    onToggled: checked => Settings.data.noctaliaPerformance.disableDesktopWidgets = !checked
  }

  NDivider {
    Layout.fillWidth: true
  }

  NLabel {
    Layout.fillWidth: true
    label: I18n.tr("panels.system.power-saving-section-label")
    description: I18n.tr("panels.system.power-saving-section-description")
  }

  NSpinBox {
    Layout.fillWidth: true
    label: I18n.tr("panels.system.power-saving-max-brightness-label")
    description: I18n.tr("panels.system.power-saving-max-brightness-description")
    minimum: 10
    maximum: 100
    stepSize: 5
    suffix: "%"
    value: Settings.data.powerSaving.maxBrightnessPercent
    defaultValue: Settings.getDefaultValue("powerSaving.maxBrightnessPercent")
    onValueChanged: Settings.data.powerSaving.maxBrightnessPercent = value
  }

  NSpinBox {
    Layout.fillWidth: true
    label: I18n.tr("panels.system.power-saving-refresh-rate-label")
    description: I18n.tr("panels.system.power-saving-refresh-rate-description")
    minimum: 30
    maximum: 144
    stepSize: 1
    suffix: " Hz"
    value: Settings.data.powerSaving.targetRefreshRate
    defaultValue: Settings.getDefaultValue("powerSaving.targetRefreshRate")
    onValueChanged: Settings.data.powerSaving.targetRefreshRate = value
  }

  NToggle {
    Layout.fillWidth: true
    label: I18n.tr("panels.system.power-saving-lock-clocks-label")
    description: I18n.tr("panels.system.power-saving-lock-clocks-description")
    checked: Settings.data.powerSaving.lockLowClocks
    defaultValue: Settings.getDefaultValue("powerSaving.lockLowClocks")
    onToggled: checked => Settings.data.powerSaving.lockLowClocks = checked
  }

  NToggle {
    Layout.fillWidth: true
    label: I18n.tr("panels.system.power-saving-reduce-effects-label")
    description: I18n.tr("panels.system.power-saving-reduce-effects-description")
    checked: Settings.data.powerSaving.reduceVisualEffects
    defaultValue: Settings.getDefaultValue("powerSaving.reduceVisualEffects")
    onToggled: checked => Settings.data.powerSaving.reduceVisualEffects = checked
  }
}

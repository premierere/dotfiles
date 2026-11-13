import QtQuick 6.11
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import qs.Commons
import qs.Modules.MainScreen
import qs.Services.System
import qs.Services.UI
import qs.Widgets

SmartPanel {
  id: root

  Component.onCompleted: SystemStatService.registerComponent("panel-systemstats")
  Component.onDestruction: SystemStatService.unregisterComponent("panel-systemstats")

  preferredWidth: Math.round(460 * Style.uiScaleRatio)

  panelContent: Item {
    id: panelContent
    property real contentPreferredHeight: Math.min(mainColumn.implicitHeight + Style.margin2L, 880 * Style.uiScaleRatio)
    readonly property real cardHeight: 88 * Style.uiScaleRatio

    // Get diskPath from bar's SystemMonitor widget if available, otherwise use "/"
    readonly property string diskPath: {
      const sysMonWidget = BarService.lookupWidget("SystemMonitor");
      if (sysMonWidget && sysMonWidget.diskPath) {
        return sysMonWidget.diskPath;
      }
      return "/";
    }

    ColumnLayout {
      id: mainColumn
      anchors.fill: parent
      anchors.margins: Style.marginL
      spacing: Style.marginM

      // HEADER
      NBox {
        id: headerBox
        Layout.fillWidth: true
        implicitHeight: headerRow.implicitHeight + Style.margin2M

        RowLayout {
          id: headerRow
          anchors.fill: parent
          anchors.margins: Style.marginM
          spacing: Style.marginM

          NIcon {
            icon: "device-analytics"
            pointSize: Style.fontSizeXXL
            color: Color.mPrimary
          }

          NText {
            text: I18n.tr("system-monitor.title")
            pointSize: Style.fontSizeL
            font.weight: Style.fontWeightBold
            color: Color.mOnSurface
            Layout.fillWidth: true
          }

          NIconButton {
            icon: "close"
            tooltipText: I18n.tr("common.close")
            baseSize: Style.baseWidgetSize * 0.8
            onClicked: {
              root.close();
            }
          }
        }
      }

      // SCROLLABLE CARDS & DETAILS
      NScrollView {
        id: panelScrollView
        Layout.fillWidth: true
        Layout.fillHeight: true
        horizontalPolicy: ScrollBar.AlwaysOff
        verticalPolicy: ScrollBar.AsNeeded
        reserveScrollbarSpace: false
        gradientColor: "transparent"

        ColumnLayout {
          id: cardsColumn
          width: panelScrollView.availableWidth
          spacing: Style.marginM

          // 1. CPU Card (dual-line: usage % + temperature °C)
          NBox {
            Layout.fillWidth: true
            Layout.preferredHeight: panelContent.cardHeight

            ColumnLayout {
              anchors.fill: parent
              anchors.margins: Style.marginS
              anchors.bottomMargin: Style.radiusM * 0.5
              spacing: Style.marginXS

              RowLayout {
                Layout.fillWidth: true
                spacing: Style.marginXS

                NIcon {
                  icon: "cpu-usage"
                  pointSize: Style.fontSizeXS
                  color: Color.mPrimary
                }

                NText {
                  text: `${Math.round(SystemStatService.cpuUsage)}% (${SystemStatService.cpuFreq.replace(/[^0-9.]/g, "")} GHz)`
                  pointSize: Style.fontSizeXS
                  color: Color.mPrimary
                  font.family: Settings.data.ui.fontFixed
                }

                NIcon {
                  icon: "cpu-temperature"
                  pointSize: Style.fontSizeXS
                  color: Color.mSecondary
                }

                NText {
                  text: `${Math.round(SystemStatService.cpuTemp)}°C`
                  pointSize: Style.fontSizeXS
                  color: Color.mSecondary
                  font.family: Settings.data.ui.fontFixed
                  Layout.rightMargin: Style.marginS
                }

                Item {
                  Layout.fillWidth: true
                }

                NText {
                  text: I18n.tr("system-monitor.cpu-usage")
                  pointSize: Style.fontSizeXS
                  color: Color.mOnSurfaceVariant
                }
              }

              NGraph {
                Layout.fillWidth: true
                Layout.fillHeight: true
                values: SystemStatService.cpuHistory
                values2: SystemStatService.cpuTempHistory
                minValue: 0
                maxValue: 100
                minValue2: Math.max(SystemStatService.cpuTempHistoryMin - 5, 0)
                maxValue2: Math.max(SystemStatService.cpuTempHistoryMax + 5, 1)
                color: Color.mPrimary
                color2: Color.mSecondary
                strokeWidth: Math.max(1, Style.uiScaleRatio)
                fill: true
                fillOpacity: 0.15
                updateInterval: SystemStatService.cpuUsageIntervalMs
              }
            }
          }

          // 2. GPU Card (dual-line: usage % + temperature °C)
          NBox {
            Layout.fillWidth: true
            Layout.preferredHeight: panelContent.cardHeight
            visible: SystemStatService.gpuAvailable

            ColumnLayout {
              anchors.fill: parent
              anchors.margins: Style.marginS
              anchors.bottomMargin: Style.radiusM * 0.5
              spacing: Style.marginXS

              RowLayout {
                Layout.fillWidth: true
                spacing: Style.marginXS

                NIcon {
                  icon: "device-desktop"
                  pointSize: Style.fontSizeXS
                  color: Color.mPrimary
                }

                NText {
                  text: `${Math.round(SystemStatService.gpuUsage)}%`
                  pointSize: Style.fontSizeXS
                  color: Color.mPrimary
                  font.family: Settings.data.ui.fontFixed
                }

                NIcon {
                  icon: "cpu-temperature"
                  pointSize: Style.fontSizeXS
                  color: Color.mSecondary
                }

                NText {
                  text: `${Math.round(SystemStatService.gpuTemp)}°C`
                  pointSize: Style.fontSizeXS
                  color: Color.mSecondary
                  font.family: Settings.data.ui.fontFixed
                  Layout.rightMargin: Style.marginS
                }

                Item {
                  Layout.fillWidth: true
                }

                NText {
                  text: I18n.tr("system-monitor.gpu-usage") || "GPU usage"
                  pointSize: Style.fontSizeXS
                  color: Color.mOnSurfaceVariant
                }
              }

              NGraph {
                Layout.fillWidth: true
                Layout.fillHeight: true
                values: SystemStatService.gpuUsageHistory
                values2: SystemStatService.gpuTempHistory
                minValue: 0
                maxValue: 100
                minValue2: Math.max(SystemStatService.gpuTempHistoryMin - 5, 0)
                maxValue2: Math.max(SystemStatService.gpuTempHistoryMax + 5, 1)
                color: Color.mPrimary
                color2: Color.mSecondary
                strokeWidth: Math.max(1, Style.uiScaleRatio)
                fill: true
                fillOpacity: 0.15
                updateInterval: SystemStatService.gpuIntervalMs
              }
            }
          }

          // 3. Memory Card (single-line: percent + GiB)
          NBox {
            Layout.fillWidth: true
            Layout.preferredHeight: panelContent.cardHeight

            ColumnLayout {
              anchors.fill: parent
              anchors.margins: Style.marginS
              anchors.bottomMargin: Style.radiusM * 0.5
              spacing: Style.marginXS

              RowLayout {
                Layout.fillWidth: true
                spacing: Style.marginXS

                NIcon {
                  icon: "memory"
                  pointSize: Style.fontSizeXS
                  color: Color.mPrimary
                }

                NText {
                  text: `${Math.round(SystemStatService.memPercent)}% (${(SystemStatService.memGb).toFixed(1)} GiB)`
                  pointSize: Style.fontSizeXS
                  color: Color.mPrimary
                  font.family: Settings.data.ui.fontFixed
                }

                Item {
                  Layout.fillWidth: true
                }

                NText {
                  text: I18n.tr("common.memory")
                  pointSize: Style.fontSizeXS
                  color: Color.mOnSurfaceVariant
                }
              }

              NGraph {
                Layout.fillWidth: true
                Layout.fillHeight: true
                values: SystemStatService.memHistory
                minValue: 0
                maxValue: 100
                color: Color.mPrimary
                strokeWidth: Math.max(1, Style.uiScaleRatio)
                fill: true
                fillOpacity: 0.15
                updateInterval: SystemStatService.memIntervalMs
              }
            }
          }

          // 4. Power Draw Card (single-line: total W + breakdown)
          NBox {
            Layout.fillWidth: true
            Layout.preferredHeight: panelContent.cardHeight
            visible: SystemStatService.powerUsageW > 0 || SystemStatService.cpuPowerW > 0

            ColumnLayout {
              anchors.fill: parent
              anchors.margins: Style.marginS
              anchors.bottomMargin: Style.radiusM * 0.5
              spacing: Style.marginXS

              RowLayout {
                Layout.fillWidth: true
                spacing: Style.marginXS

                NIcon {
                  icon: "bolt"
                  pointSize: Style.fontSizeXS
                  color: Color.mPrimary
                }

                NText {
                  text: `${SystemStatService.powerUsageW.toFixed(1)} W`
                  pointSize: Style.fontSizeXS
                  color: Color.mPrimary
                  font.family: Settings.data.ui.fontFixed
                }

                NText {
                  visible: SystemStatService.cpuPowerW > 0
                  text: `(CPU: ${SystemStatService.cpuPowerW.toFixed(1)} W${SystemStatService.gpuPowerW > 0 ? `, GPU: ${SystemStatService.gpuPowerW.toFixed(1)} W` : ""})`
                  pointSize: Style.fontSizeXS
                  color: Color.mOnSurfaceVariant
                  font.family: Settings.data.ui.fontFixed
                  Layout.rightMargin: Style.marginS
                }

                Item {
                  Layout.fillWidth: true
                }

                NText {
                  text: I18n.tr("system-monitor.power-usage") || "Power draw"
                  pointSize: Style.fontSizeXS
                  color: Color.mOnSurfaceVariant
                }
              }

              NGraph {
                Layout.fillWidth: true
                Layout.fillHeight: true
                values: SystemStatService.powerHistory
                minValue: 0
                maxValue: SystemStatService.powerMaxW
                color: Color.mPrimary
                strokeWidth: Math.max(1, Style.uiScaleRatio)
                fill: true
                fillOpacity: 0.15
                updateInterval: SystemStatService.powerIntervalMs
                animateScale: true
              }
            }
          }

          // 5. Network Card (dual-line: RX + TX speeds)
          NBox {
            Layout.fillWidth: true
            Layout.preferredHeight: panelContent.cardHeight

            ColumnLayout {
              anchors.fill: parent
              anchors.margins: Style.marginS
              anchors.bottomMargin: Style.radiusM * 0.5
              spacing: Style.marginXS

              RowLayout {
                Layout.fillWidth: true
                spacing: Style.marginXS

                NIcon {
                  icon: "download-speed"
                  pointSize: Style.fontSizeXS
                  color: Color.mPrimary
                }

                NText {
                  text: SystemStatService.formatSpeed(SystemStatService.rxSpeed).replace(/([0-9.]+)([A-Za-z]+)/, "$1 $2") + "/s"
                  pointSize: Style.fontSizeXS
                  color: Color.mPrimary
                  font.family: Settings.data.ui.fontFixed
                  Layout.rightMargin: Style.marginS
                }

                NIcon {
                  icon: "upload-speed"
                  pointSize: Style.fontSizeXS
                  color: Color.mSecondary
                }

                NText {
                  text: SystemStatService.formatSpeed(SystemStatService.txSpeed).replace(/([0-9.]+)([A-Za-z]+)/, "$1 $2") + "/s"
                  pointSize: Style.fontSizeXS
                  color: Color.mSecondary
                  font.family: Settings.data.ui.fontFixed
                }

                Item {
                  Layout.fillWidth: true
                }

                NText {
                  text: I18n.tr("common.network")
                  pointSize: Style.fontSizeXS
                  color: Color.mOnSurfaceVariant
                }
              }

              NGraph {
                Layout.fillWidth: true
                Layout.fillHeight: true
                values: SystemStatService.rxSpeedHistory
                values2: SystemStatService.txSpeedHistory
                minValue: 0
                maxValue: SystemStatService.rxMaxSpeed
                minValue2: 0
                maxValue2: SystemStatService.txMaxSpeed
                color: Color.mPrimary
                color2: Color.mSecondary
                strokeWidth: Math.max(1, Style.uiScaleRatio)
                fill: true
                fillOpacity: 0.15
                updateInterval: SystemStatService.networkIntervalMs
                animateScale: true
              }
            }
          }

          // 6. Disk I/O Card (dual-line: Read + Write speeds)
          NBox {
            Layout.fillWidth: true
            Layout.preferredHeight: panelContent.cardHeight

            ColumnLayout {
              anchors.fill: parent
              anchors.margins: Style.marginS
              anchors.bottomMargin: Style.radiusM * 0.5
              spacing: Style.marginXS

              RowLayout {
                Layout.fillWidth: true
                spacing: Style.marginXS

                NIcon {
                  icon: "database-import"
                  pointSize: Style.fontSizeXS
                  color: Color.mPrimary
                }

                NText {
                  text: SystemStatService.formatSpeed(SystemStatService.diskReadSpeed).replace(/([0-9.]+)([A-Za-z]+)/, "$1 $2") + "/s"
                  pointSize: Style.fontSizeXS
                  color: Color.mPrimary
                  font.family: Settings.data.ui.fontFixed
                  Layout.rightMargin: Style.marginS
                }

                NIcon {
                  icon: "database-export"
                  pointSize: Style.fontSizeXS
                  color: Color.mSecondary
                }

                NText {
                  text: SystemStatService.formatSpeed(SystemStatService.diskWriteSpeed).replace(/([0-9.]+)([A-Za-z]+)/, "$1 $2") + "/s"
                  pointSize: Style.fontSizeXS
                  color: Color.mSecondary
                  font.family: Settings.data.ui.fontFixed
                }

                Item {
                  Layout.fillWidth: true
                }

                NText {
                  text: "Disk I/O"
                  pointSize: Style.fontSizeXS
                  color: Color.mOnSurfaceVariant
                }
              }

              NGraph {
                Layout.fillWidth: true
                Layout.fillHeight: true
                values: SystemStatService.diskReadSpeedHistory
                values2: SystemStatService.diskWriteSpeedHistory
                minValue: 0
                maxValue: SystemStatService.diskReadMaxSpeed
                minValue2: 0
                maxValue2: SystemStatService.diskWriteMaxSpeed
                color: Color.mPrimary
                color2: Color.mSecondary
                strokeWidth: Math.max(1, Style.uiScaleRatio)
                fill: true
                fillOpacity: 0.15
                updateInterval: SystemStatService.diskIoIntervalMs
                animateScale: true
              }
            }
          }

          // 7. Detailed Stats section
          NBox {
            Layout.fillWidth: true
            implicitHeight: detailsColumn.implicitHeight + Style.margin2M

            ColumnLayout {
              id: detailsColumn
              anchors.left: parent.left
              anchors.right: parent.right
              anchors.top: parent.top
              anchors.margins: Style.marginM
              spacing: Style.marginXS

              // Load Average
              RowLayout {
                Layout.fillWidth: true
                spacing: Style.marginS
                visible: SystemStatService.nproc > 0

                NIcon {
                  icon: "cpu-usage"
                  pointSize: Style.fontSizeM
                  color: Color.mPrimary
                }

                NText {
                  text: I18n.tr("system-monitor.load-average") + ":"
                  pointSize: Style.fontSizeXS
                  color: Color.mOnSurfaceVariant
                }

                NText {
                  text: `${SystemStatService.loadAvg1.toFixed(2)} • ${SystemStatService.loadAvg5.toFixed(2)} • ${SystemStatService.loadAvg15.toFixed(2)}`
                  pointSize: Style.fontSizeXS
                  color: Color.mOnSurface
                  Layout.fillWidth: true
                  horizontalAlignment: Text.AlignRight
                }
              }

              // Disk usage
              RowLayout {
                Layout.fillWidth: true
                spacing: Style.marginS

                NIcon {
                  icon: "storage"
                  pointSize: Style.fontSizeM
                  color: Color.mPrimary
                }

                NText {
                  text: I18n.tr("system-monitor.disk") + ":"
                  pointSize: Style.fontSizeXS
                  color: Color.mOnSurfaceVariant
                }

                NText {
                  text: {
                    const usedGb = SystemStatService.diskUsedGb[panelContent.diskPath] || 0;
                    const sizeGb = SystemStatService.diskSizeGb[panelContent.diskPath] || 0;
                    const percent = SystemStatService.diskPercents[panelContent.diskPath] || 0;
                    return `${percent}% (${usedGb.toFixed(1)} / ${sizeGb.toFixed(1)} GB)`;
                  }
                  pointSize: Style.fontSizeXS
                  color: Color.mOnSurface
                  Layout.fillWidth: true
                  horizontalAlignment: Text.AlignRight
                  elide: Text.ElideMiddle
                }
              }

              // Swap details (only visible if swap is enabled)
              RowLayout {
                Layout.fillWidth: true
                spacing: Style.marginS
                visible: SystemStatService.swapTotalGb > 0

                NIcon {
                  icon: "exchange"
                  pointSize: Style.fontSizeM
                  color: Color.mPrimary
                }

                NText {
                  text: I18n.tr("bar.system-monitor.swap-usage-label") + ":"
                  pointSize: Style.fontSizeXS
                  color: Color.mOnSurfaceVariant
                }

                NText {
                  text: `${(SystemStatService.swapGb).toFixed(1)} / ${(SystemStatService.swapTotalGb).toFixed(1)} GiB`
                  pointSize: Style.fontSizeXS
                  color: Color.mOnSurface
                  Layout.fillWidth: true
                  horizontalAlignment: Text.AlignRight
                }
              }
            }
          }
        }
      }
    }
  }
}

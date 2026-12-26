pragma Singleton

import QtQuick 6.11
import Quickshell
import Quickshell.Services.UPower
import qs.Commons
import qs.Services.UI

Singleton {
  id: root

  readonly property var powerProfiles: PowerProfiles
  readonly property bool available: powerProfiles && powerProfiles.hasPerformanceProfile
  property int profile: powerProfiles ? powerProfiles.profile : PowerProfile.Balanced

  // Unified mode identifier: "balanced" | "performance" | "gamemode" | "powersaving"
  readonly property int switchDelaySeconds: 5
  property string pendingMode: ""
  property int pendingSeconds: 0

  readonly property string currentMode: {
    if (powerSavingMode) {
      return "powersaving";
    }
    if (gameMode) {
      return "gamemode";
    }
    if (noctaliaPerformanceMode) {
      return "performance";
    }
    if (_intendedDbusProfile !== -1) {
      if (_intendedDbusProfile === PowerProfile.Performance)
        return "performance";
      if (_intendedDbusProfile === PowerProfile.PowerSaver)
        return "powersaving";
      return "balanced";
    }
    if (available && profile === PowerProfile.Performance) {
      return "performance";
    }
    if (available && profile === PowerProfile.PowerSaver) {
      return "powersaving";
    }
    return "balanced";
  }

  // Reflects the pending selection immediately in UI controls while hardware changes wait for countdown
  readonly property string displayMode: pendingMode !== "" ? pendingMode : currentMode

  readonly property var availableModes: ["balanced", "performance", "gamemode", "powersaving"]

  // Intended destination mode updated before side-effect properties fire hooks
  property string targetMode: "balanced"

  // Managed explicitly so Game Mode can also use PowerProfile.Performance without enabling Performance Mode hooks
  property bool noctaliaPerformanceMode: false

  // Volatile game mode (MangoWM gaming overrides + scx_lavd gaming + gamemoded)
  property bool gameMode: false

  // Volatile power saving mode (single unified eco mode: low clocks, capped brightness, configured refresh rate, extra savings)
  property bool powerSavingMode: false

  property int _preEcoProfile: PowerProfile.Balanced
  property int _expectedProfile: -1
  property int _intendedDbusProfile: -1
  property int _lastSentDbusProfile: -1
  property bool _dbusWriteInFlight: false
  property int _dbusReconcileAttempts: 0
  property bool _suppressNextProfileToast: false
  property bool _suppressNextPerfToast: false
  property bool _suppressNextGameToast: false
  property bool _suppressNextEcoToast: false

  Timer {
    id: dbusApplyTimer
    interval: 380
    repeat: false
    onTriggered: {
      if (!available || _intendedDbusProfile === -1)
        return;
      const targetP = _intendedDbusProfile;
      _expectedProfile = targetP;
      expectedProfileResetTimer.restart();
      // Only treat cached profile === targetP as settled when no conflicting D-Bus write is still in-flight
      const conflictingInFlight = _dbusWriteInFlight && _lastSentDbusProfile !== -1 && _lastSentDbusProfile !== targetP;
      if (powerProfiles.profile === targetP && !conflictingInFlight) {
        Qt.callLater(() => {
                       if (root._expectedProfile === targetP && root._intendedDbusProfile === targetP && powerProfiles.profile === targetP && !root._dbusWriteInFlight) {
                         root._expectedProfile = -1;
                         root._intendedDbusProfile = -1;
                         root._lastSentDbusProfile = -1;
                         expectedProfileResetTimer.stop();
                         if (root._suppressNextProfileToast) {
                           root._suppressNextProfileToast = false;
                         }
                       }
                     });
        return;
      }
      if (powerProfiles.profile === targetP && conflictingInFlight) {
        // Keep _expectedProfile active so stale async PropertiesChanged is ignored and reconciled cleanly
        return;
      }
      try {
        _lastSentDbusProfile = targetP;
        _dbusWriteInFlight = true;
        powerProfiles.profile = targetP;
      } catch (e) {
        _expectedProfile = -1;
        _intendedDbusProfile = -1;
        _lastSentDbusProfile = -1;
        _dbusWriteInFlight = false;
        Logger.e("PowerProfileService", "Failed to set D-Bus profile:", e);
      }
    }
  }

  Timer {
    id: expectedProfileResetTimer
    interval: 1500
    repeat: false
    onTriggered: {
      if (available && root._intendedDbusProfile !== -1 && powerProfiles.profile !== root._intendedDbusProfile && root._dbusReconcileAttempts < 1) {
        // Reconcile once if Qt/D-Bus skipped or dropped an intermediate property assignment
        const targetP = root._intendedDbusProfile;
        root._dbusReconcileAttempts += 1;
        root._expectedProfile = targetP;
        root._lastSentDbusProfile = targetP;
        root._dbusWriteInFlight = true;
        expectedProfileResetTimer.restart();
        try {
          powerProfiles.profile = targetP;
          return;
        } catch (e) {
          Logger.e("PowerProfileService", "Failed to reconcile D-Bus profile:", e);
        }
      }
      root._expectedProfile = -1;
      root._intendedDbusProfile = -1;
      root._lastSentDbusProfile = -1;
      root._dbusWriteInFlight = false;
      root._dbusReconcileAttempts = 0;
      root._suppressNextProfileToast = false;
    }
  }

  function _setDbusProfile(p) {
    if (!available)
      return;
    _intendedDbusProfile = p;
    _expectedProfile = p;
    _dbusReconcileAttempts = 0;
    dbusApplyTimer.restart();
  }

  function normalizeMode(mode) {
    const m = (mode || "").toString().toLowerCase().trim();
    if (m === "powersaving" || m === "power-saving" || m === "eco" || m === "powersaver" || m === "power-saver")
      return "powersaving";
    if (m === "gamemode" || m === "game-mode" || m === "game")
      return "gamemode";
    if (m === "performance")
      return "performance";
    if (m === "balanced")
      return "balanced";
    return "";
  }

  function getModeName(mode) {
    const m = normalizeMode(mode || currentMode);
    switch (m) {
    case "powersaving":
      return I18n.tr("common.power-saving");
    case "gamemode":
      return "Game Mode";
    case "performance":
      return I18n.tr("common.performance");
    case "balanced":
    default:
      return I18n.tr("common.balanced");
    }
  }

  function getModeIcon(mode) {
    const m = normalizeMode(mode || currentMode);
    switch (m) {
    case "powersaving":
      return "battery-eco";
    case "gamemode":
      return "device-gamepad-2";
    case "performance":
      return "performance";
    case "balanced":
    default:
      return "balanced";
    }
  }

  function getName(p) {
    if (p === undefined)
      return getModeName(currentMode);

    if (typeof p === "string")
      return getModeName(p);

    if (!available)
      return "Unknown";

    switch (p) {
    case PowerProfile.Performance:
      return getModeName("performance");
    case PowerProfile.Balanced:
      return getModeName("balanced");
    case PowerProfile.PowerSaver:
      return getModeName("powersaving");
    default:
      return "Unknown";
    }
  }

  function getIcon(p) {
    if (p === undefined)
      return getModeIcon(currentMode);

    if (typeof p === "string")
      return getModeIcon(p);

    if (!available)
      return "balanced";

    switch (p) {
    case PowerProfile.Performance:
      return "performance";
    case PowerProfile.Balanced:
      return "balanced";
    case PowerProfile.PowerSaver:
      return "battery-eco";
    default:
      return "balanced";
    }
  }

  function init() {
    Logger.d("PowerProfileService", "Service started");
    if (available && powerProfiles.profile === PowerProfile.Performance && !gameMode && !powerSavingMode) {
      noctaliaPerformanceMode = true;
    }
  }

  Timer {
    id: switchCountdownTimer
    interval: 1000
    repeat: true
    onTriggered: {
      if (root.pendingMode === "") {
        root.pendingSeconds = 0;
        stop();
        return;
      }
      root.pendingSeconds -= 1;
      if (root.pendingSeconds <= 0) {
        const target = root.pendingMode;
        root.pendingMode = "";
        root.pendingSeconds = 0;
        stop();
        root._applyModeImmediate(target);
        return;
      }
      root._updateCountdownToast(false, false);
    }
  }

  function _updateCountdownToast(resetProgress, reopenIfHidden) {
    if (pendingMode === "") {
      return;
    }
    const modeLabel = getModeName(pendingMode);
    const desc = I18n.tr("toast.power-profile.switching-countdown", {
                           "mode": modeLabel,
                           "seconds": pendingSeconds
                         });
    ToastService.updateNotice(modeLabel, desc, getModeIcon(pendingMode), resetProgress ? (switchDelaySeconds + 1) * 1000 : -1, I18n.tr("common.cancel"), () => root.cancelPendingSwitch(false), reopenIfHidden);
  }

  function cancelPendingSwitch(showToast = true) {
    const hadPending = pendingMode !== "";
    switchCountdownTimer.stop();
    pendingMode = "";
    pendingSeconds = 0;
    targetMode = currentMode;
    if (showToast && hadPending) {
      ToastService.updateNotice(getModeName(currentMode), I18n.tr("toast.power-profile.switch-cancelled"), getModeIcon(currentMode), 1800, "", null, true);
    }
  }

  function _showModeToast(modeName, iconName) {
    ToastService.showNotice(I18n.tr("toast.power-profile.profile-name", {
                                      "profile": modeName
                                    }), I18n.tr("toast.power-profile.changed"), iconName);
  }

  function setMode(mode) {
    const target = normalizeMode(mode);
    if (!target)
      return;

    // Selecting the currently active mode cancels any pending transition
    if (target === currentMode) {
      if (pendingMode !== "") {
        cancelPendingSwitch(true);
      }
      return;
    }

    pendingMode = target;
    pendingSeconds = switchDelaySeconds;
    switchCountdownTimer.restart();
    _updateCountdownToast(true, true);
  }

  function _applyModeImmediate(target) {
    if (!target || target === currentMode)
      return;

    const wasEco = powerSavingMode;
    const wasGame = gameMode;
    targetMode = target;

    if (target === "powersaving") {
      _preEcoProfile = PowerProfile.Balanced;
      powerSavingMode = true;
      if (gameMode) {
        _suppressNextGameToast = true;
        gameMode = false;
      }
      if (noctaliaPerformanceMode) {
        _suppressNextPerfToast = true;
        noctaliaPerformanceMode = false;
      }
      _suppressNextProfileToast = true;
      _setDbusProfile(PowerProfile.PowerSaver);
      return;
    }

    if (target === "gamemode") {
      if (powerSavingMode) {
        _suppressNextEcoToast = true;
        powerSavingMode = false;
      }
      if (noctaliaPerformanceMode) {
        _suppressNextPerfToast = true;
        noctaliaPerformanceMode = false;
      }
      if (!gameMode) {
        gameMode = true;
      }
      if (available) {
        _suppressNextProfileToast = true;
        _setDbusProfile(PowerProfile.Performance);
      }
      return;
    }

    if (target === "performance") {
      if (powerSavingMode) {
        _suppressNextEcoToast = true;
        powerSavingMode = false;
      }
      if (gameMode) {
        _suppressNextGameToast = true;
        gameMode = false;
      }
      if (!noctaliaPerformanceMode) {
        _suppressNextPerfToast = available;
        noctaliaPerformanceMode = true;
      }
      _setDbusProfile(PowerProfile.Performance);
      return;
    }

    // target === "balanced"
    if (noctaliaPerformanceMode) {
      _suppressNextPerfToast = available;
      noctaliaPerformanceMode = false;
    }
    if (gameMode) {
      _suppressNextGameToast = true;
      gameMode = false;
    }
    if (powerSavingMode) {
      _suppressNextEcoToast = true;
      powerSavingMode = false;
    }
    if (available) {
      if (powerProfiles.profile !== PowerProfile.Balanced || _intendedDbusProfile !== -1 || dbusApplyTimer.running) {
        _suppressNextProfileToast = false;
        _setDbusProfile(PowerProfile.Balanced);
      } else if (wasEco || wasGame) {
        _showModeToast(getModeName("balanced"), "balanced");
      }
    } else if (wasEco || wasGame) {
      _showModeToast(getModeName("balanced"), "balanced");
    }
  }

  function setProfile(p) {
    if (!available)
      return;
    if (p === PowerProfile.Performance) {
      setMode("performance");
    } else if (p === PowerProfile.PowerSaver) {
      setMode("powersaving");
    } else {
      setMode("balanced");
    }
  }

  function cycleMode() {
    const idx = availableModes.indexOf(displayMode);
    const nextIdx = (idx >= 0) ? ((idx + 1) % availableModes.length) : 0;
    setMode(availableModes[nextIdx]);
  }

  function cycleModeReverse() {
    const idx = availableModes.indexOf(displayMode);
    const prevIdx = (idx >= 0) ? ((idx - 1 + availableModes.length) % availableModes.length) : 0;
    setMode(availableModes[prevIdx]);
  }

  function cycleProfile() {
    cycleMode();
  }

  function cycleProfileReverse() {
    cycleModeReverse();
  }

  function isDefault() {
    return currentMode === "balanced";
  }

  Connections {
    target: powerProfiles
    function onProfileChanged() {
      root.profile = powerProfiles.profile;

      if (root._dbusWriteInFlight && root._lastSentDbusProfile !== -1 && root.profile === root._lastSentDbusProfile) {
        root._dbusWriteInFlight = false;
        if (root._expectedProfile === -1) {
          root._lastSentDbusProfile = -1;
          return;
        }
      }

      // Ignore intermediate async D-Bus signals until our own target lands
      if (root._expectedProfile !== -1 || dbusApplyTimer.running || root._dbusWriteInFlight) {
        if (dbusApplyTimer.running) {
          return;
        }
        if (root.profile !== root._expectedProfile) {
          if (root._intendedDbusProfile !== -1 && root.profile !== root._intendedDbusProfile) {
            const targetP = root._intendedDbusProfile;
            root._expectedProfile = targetP;
            root._lastSentDbusProfile = targetP;
            root._dbusWriteInFlight = true;
            expectedProfileResetTimer.restart();
            Qt.callLater(() => {
                           if (available && root._intendedDbusProfile === targetP && !dbusApplyTimer.running && powerProfiles.profile !== targetP) {
                             try {
                               powerProfiles.profile = targetP;
                             } catch (e) {
                               Logger.e("PowerProfileService", "Failed to reconcile stale D-Bus profile:", e);
                             }
                           }
                         });
          }
          return;
        }
        root._expectedProfile = -1;
        root._intendedDbusProfile = -1;
        root._lastSentDbusProfile = -1;
        root._dbusWriteInFlight = false;
        root._dbusReconcileAttempts = 0;
        expectedProfileResetTimer.stop();
        if (root._suppressNextProfileToast) {
          root._suppressNextProfileToast = false;
          return;
        }
        const profileName = root.getName(root.profile);
        if (profileName !== "Unknown") {
          root._showModeToast(profileName, root.getIcon(root.profile));
        }
        return;
      }

      // External D-Bus change (e.g., powerprofilesctl / AC daemon)
      if (root.pendingMode !== "") {
        root.cancelPendingSwitch(false);
      }
      if (root.profile === PowerProfile.Performance) {
        if (root.powerSavingMode) {
          root._suppressNextEcoToast = true;
          root.powerSavingMode = false;
        }
        if (!root.gameMode && !root.noctaliaPerformanceMode) {
          root._suppressNextPerfToast = true;
          root.noctaliaPerformanceMode = true;
        }
      } else if (root.profile === PowerProfile.PowerSaver) {
        if (root.noctaliaPerformanceMode) {
          root._suppressNextPerfToast = true;
          root.noctaliaPerformanceMode = false;
        }
        if (root.gameMode) {
          root._suppressNextGameToast = true;
          root.gameMode = false;
        }
        if (!root.powerSavingMode) {
          root._preEcoProfile = PowerProfile.Balanced;
          root._suppressNextProfileToast = true;
          root.powerSavingMode = true;
        }
      } else {
        if (root.noctaliaPerformanceMode) {
          root._suppressNextPerfToast = true;
          root.noctaliaPerformanceMode = false;
        }
        if (root.gameMode) {
          root._suppressNextGameToast = true;
          root.gameMode = false;
        }
        if (root.powerSavingMode) {
          root._suppressNextEcoToast = true;
          root.powerSavingMode = false;
        }
      }
      root.targetMode = root.currentMode;

      if (root._suppressNextProfileToast) {
        root._suppressNextProfileToast = false;
        return;
      }

      const extName = root.getName(root.profile);
      if (extName !== "Unknown") {
        root._showModeToast(extName, root.getIcon(root.profile));
      }
    }
  }

  // Unified Noctalia Performance Mode (mirrors PowerProfile.Performance)
  function toggleNoctaliaPerformance() {
    setNoctaliaPerformance(!noctaliaPerformanceMode);
  }

  function setNoctaliaPerformance(value) {
    if (value) {
      setMode("performance");
    } else if (noctaliaPerformanceMode || pendingMode === "performance") {
      setMode("balanced");
    }
  }

  onNoctaliaPerformanceModeChanged: {
    if (_suppressNextPerfToast) {
      _suppressNextPerfToast = false;
    } else if (noctaliaPerformanceMode) {
      ToastService.showNotice(I18n.tr("toast.noctalia-performance.label"), I18n.tr("toast.noctalia-performance.enabled"), "rocket");
    } else {
      ToastService.showNotice(I18n.tr("toast.noctalia-performance.label"), I18n.tr("toast.noctalia-performance.disabled"), "rocket-off");
    }
  }

  // Noctalia Game Mode
  function toggleGameMode() {
    setGameMode(displayMode !== "gamemode");
  }

  function setGameMode(value) {
    if (value) {
      setMode("gamemode");
      return;
    }
    if (!gameMode && pendingMode !== "gamemode") {
      return;
    }
    setMode("balanced");
  }

  onGameModeChanged: {
    if (gameMode) {
      if (noctaliaPerformanceMode) {
        _suppressNextPerfToast = true;
        noctaliaPerformanceMode = false;
      }
      if (powerSavingMode) {
        _suppressNextEcoToast = true;
        powerSavingMode = false;
      }
      if (_suppressNextGameToast) {
        _suppressNextGameToast = false;
      } else {
        ToastService.showNotice("Game Mode", I18n.tr("toast.power-profile.changed"), "device-gamepad-2");
      }
    } else {
      if (_suppressNextGameToast) {
        _suppressNextGameToast = false;
      } else {
        ToastService.showNotice("Game Mode", I18n.tr("toast.power-profile.changed"), "balanced");
      }
    }
  }

  // Noctalia Power Saving Mode
  function togglePowerSaving() {
    setPowerSaving(displayMode !== "powersaving");
  }

  function setPowerSaving(value) {
    if (value) {
      setMode("powersaving");
      return;
    }
    if (!powerSavingMode && pendingMode !== "powersaving") {
      return;
    }
    setMode("balanced");
  }

  onPowerSavingModeChanged: {
    if (powerSavingMode) {
      if (noctaliaPerformanceMode) {
        _suppressNextPerfToast = true;
        noctaliaPerformanceMode = false;
      }
      if (_suppressNextEcoToast) {
        _suppressNextEcoToast = false;
      } else {
        ToastService.showNotice(I18n.tr("toast.power-saving.label"), I18n.tr("toast.power-saving.enabled"), "battery-eco");
      }
    } else {
      if (_suppressNextEcoToast) {
        _suppressNextEcoToast = false;
      } else {
        ToastService.showNotice(I18n.tr("toast.power-saving.label"), I18n.tr("toast.power-saving.disabled"), "powersaver");
      }
    }
  }
}

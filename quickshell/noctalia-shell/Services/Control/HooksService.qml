pragma Singleton

import QtQuick 6.11
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Services.Power
import qs.Services.Theming
import qs.Services.UI

Singleton {
  id: root

  // Hook connections for automatic script execution
  Connections {
    target: Settings.data.colorSchemes
    function onDarkModeChanged() {
      executeDarkModeHook(Settings.data.colorSchemes.darkMode);
    }
  }

  // Pending wallpaper hook when waiting for color generation
  property var pendingWallpaperHook: null

  Connections {
    target: WallpaperService
    function onWallpaperChanged(screenName, path) {
      // Check if we need to wait for color generation
      if (Settings.data.colorSchemes.useWallpaperColors) {
        var effectiveMonitor = Settings.data.colorSchemes.monitorForColors;
        if (effectiveMonitor === "" || effectiveMonitor === undefined) {
          effectiveMonitor = Screen.name;
        }

        if (screenName === effectiveMonitor) {
          // Store pending hook and wait for colors to be generated
          root.pendingWallpaperHook = {
            path: path,
            screenName: screenName
          };
          return;
        }
      }
      // No color generation, execute immediately
      executeWallpaperHook(path, screenName);
    }
  }

  Connections {
    target: TemplateProcessor
    function onColorsGenerated() {
      // Execute pending wallpaper hook after colors are ready
      if (root.pendingWallpaperHook) {
        const hook = root.pendingWallpaperHook;
        root.pendingWallpaperHook = null;
        executeWallpaperHook(hook.path, hook.screenName);
      }
      executeColorGenerationHook();
    }
  }

  // Track lock screen state for unlock hook
  property bool wasLocked: false

  Connections {
    target: PanelService
    function onLockScreenChanged() {
      if (PanelService.lockScreen) {
        lockScreenActiveConnection.target = PanelService.lockScreen;
      }
    }
  }

  Connections {
    id: lockScreenActiveConnection
    target: PanelService.lockScreen
    function onActiveChanged() {
      // Detect lock: was unlocked, now locked
      if (!wasLocked && PanelService.lockScreen.active) {
        executeLockHook();
      }
      // Detect unlock: was locked, now not locked
      if (wasLocked && !PanelService.lockScreen.active) {
        executeUnlockHook();
      }
      wasLocked = PanelService.lockScreen.active;
    }
  }

  // Track performance, game, and power-saving mode state for hooks
  property bool wasPerformanceModeEnabled: false
  property bool wasGameModeEnabled: false
  property bool wasPowerSavingModeEnabled: false
  property bool performanceHookApplied: false

  Process {
    id: powerModeHookProcess
    onExited: (exitCode, exitStatus) => {
      if (exitCode !== 0) {
        Logger.w("HooksService", `Power mode hook failed with exit code ${exitCode}`);
      }
      if (!powerModeHookDebounceTimer.running) {
        reconcilePowerModeHooks();
      }
    }
  }

  function _currentDbusTargetProfile() {
    if (PowerProfileService.powerSavingMode) {
      return "power-saver";
    }
    if (PowerProfileService.gameMode || PowerProfileService.noctaliaPerformanceMode) {
      return "performance";
    }
    return "balanced";
  }

  function _runPowerModeScript(script, targetProfile) {
    if (!script || script === "") {
      return false;
    }
    try {
      powerModeHookProcess.command = ["env", "NOCTALIA_POWER_PROFILE=" + targetProfile, "sh", "-lc", script];
      powerModeHookProcess.running = true;
      return true;
    } catch (e) {
      Logger.e("HooksService", `Failed to execute power mode hook: ${e}`);
      return false;
    }
  }

  // Reconcile hardware scripts directly toward current desired state (skipping stale intermediate clicks)
  function reconcilePowerModeHooks() {
    if (powerModeHookProcess.running) {
      return;
    }

    const homeDir = Quickshell.env("HOME") || "";
    const perfScriptOn = (Settings.data.hooks?.enabled && Settings.data.hooks?.performanceModeEnabled) ? Settings.data.hooks.performanceModeEnabled : "";
    const perfScriptOff = Settings.data.hooks?.performanceModeDisabled || "";
    const gameScriptOn = ((Settings.data.hooks?.enabled && Settings.data.hooks?.gameModeEnabled) ? Settings.data.hooks.gameModeEnabled : "") || `${homeDir}/.local/bin/noctalia-game-mode on`;
    const gameScriptOff = ((Settings.data.hooks?.enabled && Settings.data.hooks?.gameModeDisabled) ? Settings.data.hooks.gameModeDisabled : "") || `${homeDir}/.local/bin/noctalia-game-mode off`;
    const ecoScriptOn = ((Settings.data.hooks?.enabled && Settings.data.hooks?.powerSavingModeEnabled) ? Settings.data.hooks.powerSavingModeEnabled : "") || `${homeDir}/.local/bin/noctalia-power-saving-mode on`;
    const ecoScriptOff = ((Settings.data.hooks?.enabled && Settings.data.hooks?.powerSavingModeDisabled) ? Settings.data.hooks.powerSavingModeDisabled : "") || `${homeDir}/.local/bin/noctalia-power-saving-mode off`;

    const wantPerf = PowerProfileService.noctaliaPerformanceMode && !!(Settings.data.hooks?.enabled) && (Settings.data.noctaliaPerformance?.hardwareBoost !== false) && perfScriptOn !== "";
    const wantGame = PowerProfileService.gameMode;
    const wantEco = PowerProfileService.powerSavingMode;
    const targetProfile = _currentDbusTargetProfile();

    // Always disable a leaving mode before enabling an entering mode
    if (wasPerformanceModeEnabled && !wantPerf) {
      wasPerformanceModeEnabled = false;
      const shouldRun = Settings.data.hooks?.enabled || performanceHookApplied;
      performanceHookApplied = false;
      if (shouldRun && _runPowerModeScript(perfScriptOff, targetProfile)) {
        return;
      }
      reconcilePowerModeHooks();
      return;
    }

    if (wasGameModeEnabled && !wantGame) {
      wasGameModeEnabled = false;
      if (_runPowerModeScript(gameScriptOff, targetProfile)) {
        return;
      }
      reconcilePowerModeHooks();
      return;
    }

    if (wasPowerSavingModeEnabled && !wantEco) {
      wasPowerSavingModeEnabled = false;
      if (_runPowerModeScript(ecoScriptOff, targetProfile)) {
        return;
      }
      reconcilePowerModeHooks();
      return;
    }

    if (!wasPerformanceModeEnabled && wantPerf) {
      wasPerformanceModeEnabled = true;
      performanceHookApplied = true;
      if (_runPowerModeScript(perfScriptOn, "performance")) {
        return;
      }
      reconcilePowerModeHooks();
      return;
    }

    if (!wasGameModeEnabled && wantGame) {
      wasGameModeEnabled = true;
      if (_runPowerModeScript(gameScriptOn, "performance")) {
        return;
      }
      reconcilePowerModeHooks();
      return;
    }

    if (!wasPowerSavingModeEnabled && wantEco) {
      wasPowerSavingModeEnabled = true;
      if (_runPowerModeScript(ecoScriptOn, "power-saver")) {
        return;
      }
    }
  }

  Connections {
    target: Settings.data.noctaliaPerformance
    function onHardwareBoostChanged() {
      powerModeHookDebounceTimer.restart();
    }
  }

  Connections {
    target: Settings.data.hooks
    function onEnabledChanged() {
      powerModeHookDebounceTimer.restart();
    }
  }

  // Debounce rapid bar clicks so intermediate performance/power-saving transitions are coalesced
  Timer {
    id: powerModeHookDebounceTimer
    interval: 380
    repeat: false
    onTriggered: reconcilePowerModeHooks()
  }

  Connections {
    target: PowerProfileService
    function onNoctaliaPerformanceModeChanged() {
      powerModeHookDebounceTimer.restart();
    }

    function onGameModeChanged() {
      powerModeHookDebounceTimer.restart();
    }

    function onPowerSavingModeChanged() {
      powerModeHookDebounceTimer.restart();
    }
  }

  // Execute wallpaper change hook
  function executeWallpaperHook(wallpaperPath, screenName) {
    if (!Settings.data.hooks?.enabled) {
      return;
    }

    const script = Settings.data.hooks?.wallpaperChange;
    if (!script || script === "") {
      return;
    }

    try {
      const theme = Settings.data.colorSchemes.darkMode ? "dark" : "light";
      let command = script.replace(/\$1/g, wallpaperPath);
      command = command.replace(/\$2/g, screenName || "");
      command = command.replace(/\$3/g, theme);
      Quickshell.execDetached(["sh", "-lc", command]);
      Logger.d("HooksService", `Executed wallpaper hook: ${command}`);
    } catch (e) {
      Logger.e("HooksService", `Failed to execute wallpaper hook: ${e}`);
    }
  }

  // Execute dark mode change hook
  function executeDarkModeHook(isDarkMode) {
    if (!Settings.data.hooks?.enabled) {
      return;
    }

    const script = Settings.data.hooks?.darkModeChange;
    if (!script || script === "") {
      return;
    }

    try {
      const command = script.replace(/\$1/g, isDarkMode ? "true" : "false");
      Quickshell.execDetached(["sh", "-lc", command]);
      Logger.d("HooksService", `Executed dark mode hook: ${command}`);
    } catch (e) {
      Logger.e("HooksService", `Failed to execute dark mode hook: ${e}`);
    }
  }

  // Execute screen lock hook
  function executeLockHook() {
    if (!Settings.data.hooks?.enabled) {
      return;
    }

    const script = Settings.data.hooks?.screenLock;
    if (!script || script === "") {
      return;
    }

    try {
      // Pass "lock" as $1 via shell arguments so the script receives it
      Quickshell.execDetached(["sh", "-lc", script, "lock-hook", "lock"]);
      Logger.d("HooksService", `Executed screen lock hook: ${script}`);
    } catch (e) {
      Logger.e("HooksService", `Failed to execute screen lock hook: ${e}`);
    }
  }

  // Execute screen unlock hook
  function executeUnlockHook() {
    if (!Settings.data.hooks?.enabled) {
      return;
    }

    const script = Settings.data.hooks?.screenUnlock;
    if (!script || script === "") {
      return;
    }

    try {
      // Pass "unlock" as $1 via shell arguments so the script receives it
      Quickshell.execDetached(["sh", "-lc", script, "unlock-hook", "unlock"]);
      Logger.d("HooksService", `Executed screen unlock hook: ${script}`);
    } catch (e) {
      Logger.e("HooksService", `Failed to execute screen unlock hook: ${e}`);
    }
  }

  // Compatibility wrappers delegating to state-based power mode hook reconciliation
  function executePerformanceModeEnabledHook() {
    reconcilePowerModeHooks();
  }

  function executePerformanceModeDisabledHook() {
    reconcilePowerModeHooks();
  }

  function executePowerSavingModeEnabledHook() {
    reconcilePowerModeHooks();
  }

  function executePowerSavingModeDisabledHook() {
    reconcilePowerModeHooks();
  }

  // Execute color generation hook
  function executeColorGenerationHook() {
    if (!Settings.data.hooks?.enabled) {
      return;
    }

    const script = Settings.data.hooks?.colorGeneration;
    if (!script || script === "") {
      return;
    }

    try {
      const theme = Settings.data.colorSchemes.darkMode ? "dark" : "light";
      const command = script.replace(/\$1/g, theme);
      Quickshell.execDetached(["sh", "-lc", command]);
      Logger.d("HooksService", `Executed color generation hook: ${command}`);
    } catch (e) {
      Logger.e("HooksService", `Failed to execute color generation hook: ${e}`);
    }
  }

  // Blocking power hook infrastructure
  property var pendingPowerCallback: null

  Process {
    id: powerHookProcess
    onExited: (exitCode, exitStatus) => {
      if (exitCode !== 0) {
        Logger.w("HooksService", `Power hook failed with exit code ${exitCode}`);
      }

      if (pendingPowerCallback !== null) {
        const callback = pendingPowerCallback;
        pendingPowerCallback = null;
        callback();
      }
    }
  }

  function runPowerHook(script, callback) {
    pendingPowerCallback = callback;
    powerHookProcess.command = ["sh", "-lc", script];
    powerHookProcess.running = true;
  }

  function executeSessionHook(action, callback) {
    if (!Settings.data.hooks?.enabled) {
      callback();

      return;
    }

    const script = Settings.data.hooks?.session;
    if (!script) {
      callback();

      return;
    }

    Logger.i("HooksService", `Executing session hook for ${action}`);
    runPowerHook(`${script} ${action}`, callback);
  }

  // Execute startup hook
  function executeStartupHook() {
    if (!Settings.data.hooks?.enabled) {
      return;
    }

    const script = Settings.data.hooks?.startup;
    if (!script || script === "") {
      return;
    }

    try {
      Quickshell.execDetached(["sh", "-lc", script]);
      Logger.d("HooksService", `Executed startup hook: ${script}`);
    } catch (e) {
      Logger.e("HooksService", `Failed to execute startup hook: ${e}`);
    }
  }

  // Initialize the service
  function init() {
    Logger.i("HooksService", "Service started");
    // Initialize lock screen state tracking
    Qt.callLater(() => {
                   if (PanelService.lockScreen) {
                     wasLocked = PanelService.lockScreen.active;
                     lockScreenActiveConnection.target = PanelService.lockScreen;
                   }
                   // Initialize performance, game, and power saving mode state tracking
                   wasPerformanceModeEnabled = PowerProfileService.noctaliaPerformanceMode && !!(Settings.data.hooks?.enabled) && (Settings.data.noctaliaPerformance?.hardwareBoost !== false) && !!(Settings.data.hooks?.performanceModeEnabled);
                   performanceHookApplied = wasPerformanceModeEnabled;
                   wasGameModeEnabled = PowerProfileService.gameMode;
                   wasPowerSavingModeEnabled = PowerProfileService.powerSavingMode;
                   // Execute startup hook
                   executeStartupHook();
                 });
  }
}

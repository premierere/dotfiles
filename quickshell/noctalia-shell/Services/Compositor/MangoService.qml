import QtQuick 6.11
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.Commons
import qs.Services.Keyboard

Item {
  id: root

  // ===== PUBLIC INTERFACE (CompositorService compatibility) =====

  property ListModel workspaces: ListModel {}
  property var windows: []
  property int focusedWindowIndex: -1
  property bool initialized: false

  signal workspaceChanged
  signal activeWindowChanged
  signal windowListChanged
  signal displayScalesChanged

  // ===== MANGOSERVICE-SPECIFIC PROPERTIES =====

  property string selectedMonitor: ""
  property string currentLayoutSymbol: ""

  // ===== INTERNAL STATE =====

  QtObject {
    id: internal

    // Output name to stable numeric index mapping for unique workspace IDs
    property var outputIndices: ({})
    property int outputCounter: 0

    // Monitor metadata & scales: Map<OutputName, { name, scale, width, height, x, y }>
    property var monitorCache: ({})

    // Signatures to avoid redundant signals
    property string lastWorkspaceSignature: ""
    property string lastWindowSignature: ""
    property string lastKeyboardLayout: ""

    function ensureOutputIndex(outputName) {
      if (!outputName) {
        return 0;
      }
      if (internal.outputIndices[outputName] === undefined) {
        internal.outputIndices[outputName] = internal.outputCounter++;
      }
      return internal.outputIndices[outputName];
    }

    function findToplevelHandle(client) {
      if (!ToplevelManager.toplevels) {
        return null;
      }
      const toplevels = ToplevelManager.toplevels.values || [];
      const appId = client.appid || "";
      const title = client.title || "";
      const focused = !!client.is_focused;

      // Prefer exact match including activation state
      for (let i = 0; i < toplevels.length; i++) {
        const tl = toplevels[i];
        if (!tl) {
          continue;
        }
        const tlApp = tl.appId || tl.wayland?.appId || "";
        const tlTitle = tl.title || tl.wayland?.title || "";
        if (tlApp === appId && tlTitle === title && (!!tl.activated) === focused) {
          return tl;
        }
      }

      // Fallback match by appId + title
      for (let i = 0; i < toplevels.length; i++) {
        const tl = toplevels[i];
        if (!tl) {
          continue;
        }
        const tlApp = tl.appId || tl.wayland?.appId || "";
        const tlTitle = tl.title || tl.wayland?.title || "";
        if (tlApp === appId && tlTitle === title) {
          return tl;
        }
      }

      return null;
    }

    function handleMonitorsPayload(jsonLine) {
      const trimmed = jsonLine.trim();
      if (!trimmed) {
        return;
      }

      let payload;
      try {
        payload = JSON.parse(trimmed);
      } catch (e) {
        Logger.w("MangoService", "Failed to parse monitor JSON:", e);
        return;
      }

      const monitors = payload.monitors;
      if (!Array.isArray(monitors)) {
        return;
      }

      const workspaceList = [];
      const scalesMap = {};
      let scalesChanged = false;

      for (let i = 0; i < monitors.length; i++) {
        const mon = monitors[i];
        const outputName = mon.name || "";
        if (!outputName) {
          continue;
        }

        const outputIdx = ensureOutputIndex(outputName);

        if (mon.active) {
          root.selectedMonitor = outputName;
          root.currentLayoutSymbol = mon.layout_symbol || "";

          if (mon.keyboardlayout && mon.keyboardlayout !== internal.lastKeyboardLayout) {
            internal.lastKeyboardLayout = mon.keyboardlayout;
            if (KeyboardLayoutService) {
              KeyboardLayoutService.setCurrentLayout(mon.keyboardlayout);
            }
          }
        }

        const scaleVal = (typeof mon.scale === "number" && mon.scale > 0) ? mon.scale : 1.0;
        const prevMon = internal.monitorCache[outputName];
        if (!prevMon || prevMon.scale !== scaleVal || prevMon.width !== mon.width || prevMon.height !== mon.height || prevMon.x !== mon.x || prevMon.y !== mon.y) {
          scalesChanged = true;
        }

        scalesMap[outputName] = {
          name: outputName,
          scale: scaleVal,
          width: mon.width || 0,
          height: mon.height || 0,
          x: mon.x || 0,
          y: mon.y || 0
        };

        const tags = Array.isArray(mon.tags) ? mon.tags : [];
        for (let ti = 0; ti < tags.length; ti++) {
          const tag = tags[ti];
          const tagId = tag.index || (ti + 1);
          const uniqueId = outputIdx * 100 + tagId;

          workspaceList.push({
            id: uniqueId,
            idx: tagId,
            name: tagId.toString(),
            output: outputName,
            isActive: !!tag.is_active,
            isFocused: !!tag.is_active && !!mon.active,
            isUrgent: !!tag.is_urgent,
            isOccupied: (tag.client_count || 0) > 0
          });
        }
      }

      internal.monitorCache = scalesMap;
      if (scalesChanged) {
        if (CompositorService && CompositorService.onDisplayScalesUpdated) {
          CompositorService.onDisplayScalesUpdated(scalesMap);
        }
        root.displayScalesChanged();
      }

      workspaceList.sort((a, b) => a.id - b.id);

      const wsSig = JSON.stringify(workspaceList);
      if (wsSig !== internal.lastWorkspaceSignature) {
        internal.lastWorkspaceSignature = wsSig;
        root.workspaces.clear();
        for (let k = 0; k < workspaceList.length; k++) {
          root.workspaces.append(workspaceList[k]);
        }
        root.workspaceChanged();
      }
    }

    function handleClientsPayload(jsonLine) {
      const trimmed = jsonLine.trim();
      if (!trimmed) {
        return;
      }

      let payload;
      try {
        payload = JSON.parse(trimmed);
      } catch (e) {
        Logger.w("MangoService", "Failed to parse clients JSON:", e);
        return;
      }

      const clients = payload.clients;
      if (!Array.isArray(clients)) {
        return;
      }

      const windowList = [];
      let newFocusedIdx = -1;

      for (let i = 0; i < clients.length; i++) {
        const client = clients[i];
        if (!client) {
          continue;
        }

        const outputName = client.monitor || root.selectedMonitor || "";
        const outputIdx = ensureOutputIndex(outputName);
        const tags = Array.isArray(client.tags) && client.tags.length > 0 ? client.tags : [1];
        const primaryTagId = tags[0];
        const workspaceId = outputIdx * 100 + primaryTagId;

        const appId = client.appid || "";
        const title = client.title || "";
        const isFocused = !!client.is_focused;

        const winObj = {
          id: client.id,
          foreignToplevelId: client.foreign_toplevel_id || "",
          title: title,
          appId: appId,
          class: appId,
          workspaceId: workspaceId,
          isFocused: isFocused,
          output: outputName,
          fullscreen: !!client.is_fullscreen,
          floating: !!client.is_floating,
          minimized: !!client.is_minimized,
          x: client.x || 0,
          y: client.y || 0,
          width: client.width || 0,
          height: client.height || 0,
          tagIdx: primaryTagId,
          isUrgent: !!client.is_urgent,
          isVisible: !!client.is_visible
        };
        const tlHandle = findToplevelHandle(client);
        if (tlHandle) {
          winObj.handle = tlHandle;
        }
        windowList.push(winObj);
      }

      // Deterministic ordering by output, tag, position, and client ID
      windowList.sort((a, b) => {
        if (a.workspaceId !== b.workspaceId) {
          return a.workspaceId - b.workspaceId;
        }
        if (a.x !== b.x) {
          return a.x - b.x;
        }
        if (a.y !== b.y) {
          return a.y - b.y;
        }
        return a.id - b.id;
      });

      for (let i = 0; i < windowList.length; i++) {
        if (windowList[i].isFocused) {
          newFocusedIdx = i;
          break;
        }
      }

      const winSig = JSON.stringify(windowList.map(w => `${w.id}:${w.workspaceId}:${w.isFocused}:${w.fullscreen}:${w.isUrgent}:${w.isVisible}:${w.title}:${w.appId}`));
      if (winSig !== internal.lastWindowSignature) {
        internal.lastWindowSignature = winSig;
        root.windows = windowList;
        root.windowListChanged();
      }

      if (newFocusedIdx !== root.focusedWindowIndex) {
        root.focusedWindowIndex = newFocusedIdx;
        root.activeWindowChanged();
      }
    }
  }

  // ===== PERSISTENT MMSG WATCH STREAMS =====

  Process {
    id: monitorsWatch
    command: ["mmsg", "watch", "all-monitors"]
    running: false

    stdout: SplitParser {
      onRead: line => {
        internal.handleMonitorsPayload(line);
      }
    }

    onExited: code => {
      if (root.initialized) {
        Logger.w("MangoService", "monitorsWatch exited with code", code, "- restarting");
        monitorsRestartTimer.restart();
      }
    }
  }

  Timer {
    id: monitorsRestartTimer
    interval: 1000
    repeat: false
    onTriggered: {
      if (root.initialized && !monitorsWatch.running) {
        monitorsWatch.running = true;
      }
    }
  }

  Process {
    id: clientsWatch
    command: ["mmsg", "watch", "all-clients"]
    running: false

    stdout: SplitParser {
      onRead: line => {
        internal.handleClientsPayload(line);
      }
    }

    onExited: code => {
      if (root.initialized) {
        Logger.w("MangoService", "clientsWatch exited with code", code, "- restarting");
        clientsRestartTimer.restart();
      }
    }
  }

  Timer {
    id: clientsRestartTimer
    interval: 1000
    repeat: false
    onTriggered: {
      if (root.initialized && !clientsWatch.running) {
        clientsWatch.running = true;
      }
    }
  }

  // Fallback one-shot monitor scale query
  Process {
    id: scaleQuery
    command: ["mmsg", "get", "all-monitors"]
    running: false

    stdout: SplitParser {
      onRead: line => {
        internal.handleMonitorsPayload(line);
      }
    }
  }

  // ===== PUBLIC FUNCTIONS =====

  function initialize() {
    if (initialized) {
      return;
    }

    Logger.i("MangoService", "Initializing native MangoWM 0.19+ integration via mmsg JSON IPC");
    initialized = true;
    monitorsWatch.running = true;
    clientsWatch.running = true;
  }

  function queryDisplayScales() {
    if (!scaleQuery.running) {
      scaleQuery.running = true;
    }
  }

  function switchToWorkspace(workspace) {
    const tagId = workspace.idx || workspace.id || 1;
    Quickshell.execDetached(["mmsg", "dispatch", "view," + tagId + ",0"]);
  }

  function scrollWorkspaceContent(direction) {
    const dir = direction < 0 ? "left" : "right";
    Quickshell.execDetached(["mmsg", "dispatch", "focusdir," + dir]);
  }

  function focusWindow(window) {
    if (window && window.id !== undefined && window.id !== null) {
      if (window.tagIdx && window.isVisible === false) {
        Quickshell.execDetached(["sh", "-c", "mmsg dispatch view," + window.tagIdx + ",0 && mmsg dispatch focusid client," + window.id]);
      } else {
        Quickshell.execDetached(["mmsg", "dispatch", "focusid", "client," + window.id]);
      }
    } else if (window && window.handle && typeof window.handle.activate === "function") {
      window.handle.activate();
    } else if (window && window.workspaceId) {
      switchToWorkspace({
        id: window.workspaceId,
        output: window.output
      });
    }
  }

  function closeWindow(window) {
    if (window && window.id !== undefined && window.id !== null) {
      Quickshell.execDetached(["mmsg", "dispatch", "killclient", "client," + window.id]);
    } else if (window && window.handle && typeof window.handle.close === "function") {
      window.handle.close();
    } else {
      Quickshell.execDetached(["mmsg", "dispatch", "killclient"]);
    }
  }

  function turnOffMonitors() {
    Quickshell.execDetached(["mmsg", "dispatch", "sleep_monitor"]);
  }

  function turnOnMonitors() {
    Quickshell.execDetached(["mmsg", "dispatch", "wakeup_monitor"]);
  }

  function logout() {
    Quickshell.execDetached(["mmsg", "dispatch", "quit"]);
  }

  function cycleKeyboardLayout() {
    Quickshell.execDetached(["mmsg", "dispatch", "switch_keyboard_layout"]);
  }

  function getFocusedScreen() {
    return null;
  }

  function spawn(command) {
    try {
      Quickshell.execDetached(command);
    } catch (e) {
      Logger.e("MangoService", "Failed to spawn command:", e);
    }
  }
}

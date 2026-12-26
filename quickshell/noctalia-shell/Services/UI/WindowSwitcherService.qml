pragma Singleton

import QtQuick 6.11
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Services.Compositor

Singleton {
  id: root

  property bool active: false
  property var windows: []
  property var workspaceGroups: []
  property int selectedIndex: 0
  property var previewPaths: ({})
  property int _captureRev: 0

  readonly property string _captureScriptPath: Quickshell.shellDir + "/Scripts/python/capture-windows.py"
  readonly property string _previewDir: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/noctalia-winpreviews"
  readonly property string _fifoBase: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/noctalia-winsw"

  readonly property var selectedWindow: (active && selectedIndex >= 0 && selectedIndex < windows.length) ? windows[selectedIndex] : null

  readonly property int activeGroupIndex: {
    if (!selectedWindow)
      return 0;
    for (let i = 0; i < workspaceGroups.length; i++) {
      if (workspaceGroups[i].tagIdx === selectedWindow.tagIdx)
        return i;
    }
    return 0;
  }

  readonly property int activeIndexInGroup: {
    if (!selectedWindow || activeGroupIndex < 0 || activeGroupIndex >= workspaceGroups.length)
      return 0;
    const grp = workspaceGroups[activeGroupIndex];
    for (let i = 0; i < grp.windows.length; i++) {
      if (grp.windows[i].id === selectedWindow.id)
        return i;
    }
    return 0;
  }

  Process {
    id: captureProcess
    command: ["python3", root._captureScriptPath, "--daemon", root._previewDir]
    stdinEnabled: true
    running: true

    stdout: SplitParser {
      onRead: line => {
        const trimmed = line.trim();
        if (!trimmed)
          return;
        try {
          const parsed = JSON.parse(trimmed);
          if (parsed && typeof parsed === "object") {
            const merged = Object.assign({}, root.previewPaths, parsed);
            root.previewPaths = merged;
          }
        } catch (e) {
          Logger.w("WindowSwitcherService", "Failed to parse preview capture output:", e);
        }
      }
    }

    onExited: {
      captureRestartTimer.restart();
    }
  }

  Timer {
    id: captureRestartTimer
    interval: 1000
    repeat: false
    onTriggered: {
      if (!captureProcess.running)
        captureProcess.running = true;
    }
  }

  Timer {
    id: prewarmTimer
    interval: 450
    repeat: false
    onTriggered: {
      if (!root.active)
        root.capturePreviews();
    }
  }

  Timer {
    id: bootPrewarmTimer
    interval: 1500
    repeat: false
    running: true
    onTriggered: {
      if (!root.active)
        root.capturePreviews();
    }
  }

  Connections {
    target: CompositorService
    function onWindowListChanged() {
      if (root.active && root._isFocusedWindowFullscreen())
        root.cancel();
      if (!root.active)
        prewarmTimer.restart();
    }
    function onActiveWindowChanged() {
      if (root.active && root._isFocusedWindowFullscreen())
        root.cancel();
      if (!root.active)
        prewarmTimer.restart();
    }
  }

  Timer {
    id: captureDelayTimer
    interval: 35
    repeat: false
    onTriggered: {
      if (root.active)
        root.capturePreviews();
    }
  }

  Process {
    id: fifoReader
    command: [
      "python3",
      "-u",
      "-c",
      "import ctypes,os,signal,sys\ntry: ctypes.CDLL('libc.so.6').prctl(1,signal.SIGTERM)\nexcept Exception: pass\nb=sys.argv[1]\nfor s in ('.fifo','.armed'):\n  try: os.unlink(b+s)\n  except FileNotFoundError: pass\nos.mkfifo(b+'.fifo',0o600)\nfd=os.open(b+'.fifo',os.O_RDWR)\nwith os.fdopen(fd,'r',buffering=1) as f:\n  for line in f:\n    sys.stdout.write(line)\n    sys.stdout.flush()",
      root._fifoBase
    ]
    running: true

    stdout: SplitParser {
      onRead: line => {
        root._handleCommand(line.trim());
      }
    }

    onExited: {
      fifoRestartTimer.restart();
    }
  }

  Timer {
    id: fifoRestartTimer
    interval: 500
    repeat: false
    onTriggered: {
      if (!fifoReader.running)
        fifoReader.running = true;
    }
  }

  function _clearArmed() {
    Quickshell.execDetached(["rm", "-f", _fifoBase + ".armed"]);
  }

  function _handleCommand(cmd) {
    if (cmd === "next")
      step(1);
    else if (cmd === "prev")
      step(-1);
    else if (cmd === "nextWorkspace")
      stepWorkspace(1);
    else if (cmd === "prevWorkspace")
      stepWorkspace(-1);
    else if (cmd === "confirm")
      confirm();
    else if (cmd === "cancel")
      cancel();
  }

  function init() {
    if (!fifoReader.running)
      fifoReader.running = true;
    if (!captureProcess.running)
      captureProcess.running = true;
  }

  function capturePreviews() {
    if (!captureProcess.running) {
      captureProcess.running = true;
      return;
    }
    _captureRev += 1;
    captureProcess.write(String(_captureRev) + "\n");
  }

  function getPreviewUrl(win) {
    if (!win)
      return "";
    const fid = win.foreignToplevelId || "";
    let path = fid ? (previewPaths[fid] || "") : "";
    if (!path) {
      const titleKey = "title:" + (win.appId || "") + "\n" + (win.title || "");
      path = previewPaths[titleKey] || "";
    }
    return path ? ("file://" + path) : "";
  }

  function _collectOrderedWindows() {
    const list = [];
    const wsIdxById = {};
    for (let i = 0; i < CompositorService.workspaces.count; i++) {
      const ws = CompositorService.workspaces.get(i);
      if (ws && ws.id !== undefined && ws.idx !== undefined)
        wsIdxById[ws.id] = ws.idx;
    }

    for (let i = 0; i < CompositorService.windows.count; i++) {
      const w = CompositorService.windows.get(i);
      if (!w || w.id === undefined || w.id === null || w.minimized)
        continue;

      const tagIdx = (w.tagIdx !== undefined && w.tagIdx !== null)
        ? w.tagIdx
        : (wsIdxById[w.workspaceId] !== undefined ? wsIdxById[w.workspaceId] : (w.workspaceId || 1));
      const wx = (w.x !== undefined && w.x !== null) ? w.x : (w.position && w.position.x !== undefined ? w.position.x : 0);
      const wy = (w.y !== undefined && w.y !== null) ? w.y : (w.position && w.position.y !== undefined ? w.position.y : 0);

      list.push({
        id: w.id,
        foreignToplevelId: w.foreignToplevelId || "",
        title: w.title || "",
        appId: w.appId || "",
        workspaceId: w.workspaceId,
        tagIdx: tagIdx,
        output: w.output || "",
        isFocused: !!w.isFocused,
        isUrgent: !!w.isUrgent,
        isVisible: w.isVisible !== false,
        x: wx,
        y: wy
      });
    }

    // Strict order: ws1 w1, ws1 w2, ..., ws1 wlast -> ws2 w1, ws2 w2, ...
    list.sort((a, b) => {
      if (a.output !== b.output)
        return a.output < b.output ? -1 : 1;
      if (a.tagIdx !== b.tagIdx)
        return a.tagIdx - b.tagIdx;
      if (a.x !== b.x)
        return a.x - b.x;
      if (a.y !== b.y)
        return a.y - b.y;
      return a.id - b.id;
    });

    return list;
  }

  function _buildGroups(orderedList) {
    const groups = [];
    let currentTag = -1;
    let currentGroup = null;

    for (let i = 0; i < orderedList.length; i++) {
      const w = orderedList[i];
      if (!currentGroup || w.tagIdx !== currentTag) {
        currentTag = w.tagIdx;
        currentGroup = {
          tagIdx: currentTag,
          windows: [],
          startIndex: i
        };
        groups.push(currentGroup);
      }
      currentGroup.windows.push({
        id: w.id,
        foreignToplevelId: w.foreignToplevelId,
        title: w.title,
        appId: w.appId,
        workspaceId: w.workspaceId,
        tagIdx: w.tagIdx,
        output: w.output,
        isFocused: w.isFocused,
        isUrgent: w.isUrgent,
        isVisible: w.isVisible,
        flatIndex: i
      });
    }

    return groups;
  }

  function _isFocusedWindowFullscreen() {
    for (let i = 0; i < CompositorService.windows.count; i++) {
      const w = CompositorService.windows.get(i);
      if (w && w.isFocused && !!w.fullscreen)
        return true;
    }
    return false;
  }

  function _openSession() {
    const list = _collectOrderedWindows();
    if (list.length === 0)
      return false;

    windows = list;
    workspaceGroups = _buildGroups(list);
    return true;
  }

  function step(delta) {
    if (_isFocusedWindowFullscreen()) {
      cancel();
      return;
    }

    const d = delta < 0 ? -1 : 1;

    if (!active) {
      if (!_openSession())
        return;

      let focusedIdx = -1;
      for (let i = 0; i < windows.length; i++) {
        if (windows[i].isFocused) {
          focusedIdx = i;
          break;
        }
      }

      if (focusedIdx >= 0) {
        selectedIndex = (focusedIdx + d + windows.length) % windows.length;
      } else {
        const curWs = CompositorService.getCurrentWorkspace();
        const curTag = curWs && curWs.idx !== undefined ? curWs.idx : 1;
        if (d > 0) {
          const nextIdx = windows.findIndex(w => w.tagIdx > curTag);
          selectedIndex = nextIdx >= 0 ? nextIdx : 0;
        } else {
          let prevIdx = -1;
          for (let i = windows.length - 1; i >= 0; i--) {
            if (windows[i].tagIdx < curTag) {
              prevIdx = i;
              break;
            }
          }
          selectedIndex = prevIdx >= 0 ? prevIdx : (windows.length - 1);
        }
      }

      active = true;
      captureDelayTimer.restart();
      return;
    }

    if (windows.length === 0) {
      cancel();
      return;
    }

    selectedIndex = (selectedIndex + d + windows.length) % windows.length;
  }

  function stepWorkspace(delta) {
    if (_isFocusedWindowFullscreen()) {
      cancel();
      return;
    }

    const d = delta < 0 ? -1 : 1;

    if (!active) {
      if (!_openSession())
        return;

      let curTag = -1;
      for (let i = 0; i < windows.length; i++) {
        if (windows[i].isFocused) {
          curTag = windows[i].tagIdx;
          break;
        }
      }
      if (curTag < 0) {
        const curWs = CompositorService.getCurrentWorkspace();
        curTag = curWs && curWs.idx !== undefined ? curWs.idx : 1;
      }

      let curGrpIdx = -1;
      for (let i = 0; i < workspaceGroups.length; i++) {
        if (workspaceGroups[i].tagIdx === curTag) {
          curGrpIdx = i;
          break;
        }
      }

      let targetGroupIdx = 0;
      if (workspaceGroups.length > 0) {
        if (curGrpIdx >= 0) {
          targetGroupIdx = (curGrpIdx + d + workspaceGroups.length) % workspaceGroups.length;
        } else if (d > 0) {
          const nextGrp = workspaceGroups.findIndex(g => g.tagIdx > curTag);
          targetGroupIdx = nextGrp >= 0 ? nextGrp : 0;
        } else {
          let prevGrp = -1;
          for (let i = workspaceGroups.length - 1; i >= 0; i--) {
            if (workspaceGroups[i].tagIdx < curTag) {
              prevGrp = i;
              break;
            }
          }
          targetGroupIdx = prevGrp >= 0 ? prevGrp : (workspaceGroups.length - 1);
        }
        selectedIndex = workspaceGroups[targetGroupIdx].startIndex;
      }

      active = true;
      captureDelayTimer.restart();
      return;
    }

    if (workspaceGroups.length === 0) {
      cancel();
      return;
    }
    if (workspaceGroups.length === 1) {
      selectedIndex = workspaceGroups[0].startIndex;
      return;
    }

    const nextGroupIdx = (activeGroupIndex + d + workspaceGroups.length) % workspaceGroups.length;
    selectedIndex = workspaceGroups[nextGroupIdx].startIndex;
  }

  function selectFlatIndex(idx) {
    if (!active || idx < 0 || idx >= windows.length)
      return;
    selectedIndex = idx;
    confirm();
  }

  function confirm() {
    const win = selectedWindow;
    if (active && win) {
      CompositorService.focusWindow(win);
    }
    captureDelayTimer.stop();
    active = false;
    windows = [];
    workspaceGroups = [];
    selectedIndex = 0;
    _clearArmed();
    if (win)
      prewarmTimer.restart();
  }

  function cancel() {
    captureDelayTimer.stop();
    _clearArmed();
    active = false;
    windows = [];
    workspaceGroups = [];
    selectedIndex = 0;
  }
}

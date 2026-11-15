pragma Singleton

import QtQuick 6.11
import Quickshell
import Quickshell.Io
import qs.Commons

Singleton {
  id: root

  // List of detected bootloader entries: [{ id, title, icon, isCurrent }]
  property var entries: []
  property string currentEntry: ""
  property bool supported: false
  property bool isReady: false

  signal entriesUpdated

  readonly property var ignoredEntries: ({
                                           "auto-reboot-to-firmware-setup": true,
                                           "auto-reboot": true,
                                           "auto-poweroff": true
                                         })

  readonly property var tokenMap: ({
                                     "cachyos": "CachyOS",
                                     "lts": "LTS",
                                     "uefi": "UEFI",
                                     "efi": "EFI",
                                     "os": "OS",
                                     "nixos": "NixOS",
                                     "arch": "Arch",
                                     "zen": "Zen",
                                     "rt": "RT",
                                     "amd": "AMD",
                                     "intel": "Intel",
                                     "linux": "Linux",
                                     "windows": "Windows",
                                     "osx": "macOS",
                                     "macos": "macOS",
                                     "fallback": "Fallback",
                                     "hardened": "Hardened"
                                   })

  function init() {
    Logger.i("BootLoaderService", "Service started");
    refresh();
  }

  function refresh() {
    if (probeProcess.running)
      return;
    probeProcess.running = true;
  }

  function formatEntryTitle(entryId, rawTitle) {
    if (rawTitle && rawTitle.trim() !== "") {
      return rawTitle.trim();
    }

    switch (entryId) {
    case "auto-windows":
      return "Windows";
    case "auto-osx":
      return "macOS";
    case "auto-efi-shell":
      return "EFI Shell";
    case "auto-efi-default":
      return "EFI Default";
    }

    var clean = String(entryId || "").trim();
    clean = clean.replace(/\.(conf|efi)$/i, "");
    // Strip leading systemd machine-id hash if present (32 hex chars)
    clean = clean.replace(/^[0-9a-fA-F]{32}[-_]+/, "");

    var parts = clean.split(/[-_]+/).filter(p => p.length > 0);
    if (parts.length === 0)
      return entryId;

    var formatted = [];
    for (var i = 0; i < parts.length; i++) {
      var token = parts[i];
      var lower = token.toLowerCase();
      if (tokenMap[lower]) {
        formatted.push(tokenMap[lower]);
      } else {
        formatted.push(token.charAt(0).toUpperCase() + token.slice(1));
      }
    }
    return formatted.join(" ");
  }

  function resolveEntryIcon(entryId, title) {
    const combined = (String(entryId || "") + " " + String(title || "")).toLowerCase();
    if (combined.includes("windows"))
      return "brand-windows";
    if (combined.includes("osx") || combined.includes("macos") || combined.includes("apple"))
      return "brand-apple";
    if (combined.includes("ubuntu"))
      return "brand-ubuntu";
    if (combined.includes("debian"))
      return "brand-debian";
    if (combined.includes("shell"))
      return "terminal";
    if (combined.includes("lts") || combined.includes("fallback"))
      return "shield-check";
    return "terminal-2";
  }

  Process {
    id: probeProcess
    command: ["sh", "-c",
      "entries=$(systemctl reboot --boot-loader-entry=help 2>/dev/null || true); " +
      "[ -z \"$entries\" ] && exit 0; " +
      "current=$(bootctl status --no-pager 2>/dev/null | sed -n 's/^[[:space:]]*Current Entry:[[:space:]]*//p' | head -n 1); " +
      "printf 'CURRENT:%s\\n' \"$current\"; " +
      "printf '%s\\n' \"$entries\" | while IFS= read -r id; do " +
      "  [ -z \"$id\" ] && continue; " +
      "  title=''; " +
      "  for dir in /boot/loader/entries /efi/loader/entries /boot/efi/loader/entries; do " +
      "    if [ -r \"$dir/$id\" ]; then " +
      "      title=$(sed -n 's/^[[:space:]]*title[[:space:]]\\+//p' \"$dir/$id\" | head -n 1); " +
      "      [ -n \"$title\" ] && break; " +
      "    fi; " +
      "  done; " +
      "  printf 'ENTRY:%s\\t%s\\n' \"$id\" \"$title\"; " +
      "done"]

    stdout: StdioCollector {
      onStreamFinished: {
        const output = String(text || "");
        const lines = output.split(/\r?\n/);
        var detectedCurrent = "";
        var parsedEntries = [];

        for (var i = 0; i < lines.length; i++) {
          const line = lines[i];
          if (!line)
            continue;

          if (line.startsWith("CURRENT:")) {
            detectedCurrent = line.slice(8).trim();
          } else if (line.startsWith("ENTRY:")) {
            const payload = line.slice(6);
            const tabIdx = payload.indexOf("\t");
            const entryId = (tabIdx >= 0 ? payload.slice(0, tabIdx) : payload).trim();
            const rawTitle = (tabIdx >= 0 ? payload.slice(tabIdx + 1) : "").trim();

            if (!entryId || root.ignoredEntries[entryId])
              continue;

            const title = root.formatEntryTitle(entryId, rawTitle);
            parsedEntries.push({
                                 "id": entryId,
                                 "title": title,
                                 "icon": root.resolveEntryIcon(entryId, title),
                                 "isCurrent": detectedCurrent !== "" && entryId === detectedCurrent
                               });
          }
        }

        root.currentEntry = detectedCurrent;
        root.entries = parsedEntries;
        root.supported = parsedEntries.length > 0;
        root.isReady = true;
        Logger.i("BootLoaderService", `Detected ${parsedEntries.length} boot entries (current: ${detectedCurrent || "unknown"})`);
        root.entriesUpdated();
      }
    }

    stderr: StdioCollector {}
  }
}

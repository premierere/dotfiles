# Dotfiles (CachyOS / Arch + Noctalia Shell)

Personal Linux rice repository supporting multiple Wayland compositors with a shared **Noctalia Shell** (custom Quickshell v4 fork), **Ghostty / Kitty / Alacritty** theming, **Fish**, **Fastfetch**, **Fcitx5 (Ngó Sen)**, and **Google Sans Flex** + **CaskaydiaCove Nerd Font**.

## 🌿 Branches

| Branch | Compositor | Description |
| :--- | :--- | :--- |
| [`niri`](https://github.com/premierere/dotfiles/tree/niri) | **Niri** | Original scrollable-tiling Wayland rice (`config.kdl` + `niri-toggle-desktop` + `noctalia-shell`). |
| [`mangowm`](https://github.com/premierere/dotfiles/tree/mangowm) | **MangoWM (0.19+)** | Native MangoWM port (`scroller` layout, `mmsg` JSON IPC backend in `MangoService.qml`, `wlr-randr` power-saving display mode, `mango-toggle-desktop`, `mango-screenshot`). |
| [`readme`](https://github.com/premierere/dotfiles/tree/readme) | *(Default)* | Repository overview & branch guide. |

## ✨ Shared Customizations

- **Custom Noctalia Shell (`quickshell/noctalia-shell`):**
  - Vietnamese Lunar Calendar (`Âm lịch Việt Nam`) & Weather widgets
  - Top Pill OSD (`WorkspaceFocusOSD`) for workspace & focused app switches
  - Bottom Screen Hot Corners (`Mod+D` peek desktop & `Mod+Space` launcher)
  - Unified Power Modes (`Balanced` / `Performance` / `Power Saving`) with 5s countdown toast & hardware hooks
  - Bootloader reboot selector (`BootLoaderService`) & smooth brightness ramp
- **Terminals & Shell:** Ghostty (default, with cursor trail shaders), Kitty, Alacritty, Fish, Fastfetch
- **Fonts & IME:** Google Sans Flex, JetBrainsMono Nerd Font, CaskaydiaCove Nerd Font, Fcitx5 (Ngó Sen)

## 🚀 Quick Start

### Clone MangoWM edition
```bash
git clone -b mangowm https://github.com/premierere/dotfiles.git ~/dotfiles
cd ~/dotfiles
./install.sh
```

### Clone Niri edition
```bash
git clone -b niri https://github.com/premierere/dotfiles.git ~/dotfiles
cd ~/dotfiles
./install.sh
```

### Backup updates back to the active branch
```bash
./backup.sh --push
```

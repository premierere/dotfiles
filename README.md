# My Dotfiles (MangoWM / Niri + Noctalia)

These are my setups on CachyOS (should also work on Arch with minor tweaks).

Both branches share a modified [Noctalia Shell](https://github.com/noctalia-dev/noctalia-shell) (Quickshell), Kitty/Ghostty/Alacritty themes, Fish, Fastfetch, and Google Sans Flex + Nerd Fonts.

Screenshots:

![Desktop and Control Center](showcase/desktop-control-center.jpg)

| Calendar & Weather | Launcher |
| --- | --- |
| ![Calendar and Weather](showcase/calendar-weather.jpg) | ![Launcher](showcase/launcher.jpg) |

| Session Menu | Settings |
| --- | --- |
| ![Session Menu](showcase/session-menu.png) | ![Settings Panel](showcase/settings-panel.png) |

| Control Center |
| --- |
| ![Control Center](showcase/control-center.png) |

Branches:
- [`mangowm`](https://github.com/premierere/dotfiles/tree/mangowm) - MangoWM 0.19+ setup (scroller layout, `mmsg` JSON IPC, `wlr-randr` power-saving mode, `mango-toggle-desktop`, `mango-screenshot`, `mango-game-fullscreen-ws`)
- [`niri`](https://github.com/premierere/dotfiles/tree/niri) - Niri setup (`config.kdl`, `xwayland-satellite`, `niri-toggle-desktop`, `niri-game-fullscreen-ws`)
- [`readme`](https://github.com/premierere/dotfiles/tree/readme) - this branch (overview only)

What's customized in Noctalia Shell:
- native MangoWM 0.19+ backend (`MangoService.qml`)
- Vietnamese lunar calendar and weather widget
- top pill OSD for workspace/window focus changes
- bottom screen hot corners (peek desktop and launcher)
- window switcher (`Alt+Tab`) with live previews, automatically suppressed when focused on a fullscreen window
- power modes: Balanced, Performance, Game Mode, and Power Saving

Install MangoWM branch:
```bash
git clone -b mangowm https://github.com/premierere/dotfiles.git ~/dotfiles
cd ~/dotfiles
./install.sh
```

Install Niri branch:
```bash
git clone -b niri https://github.com/premierere/dotfiles.git ~/dotfiles
cd ~/dotfiles
./install.sh
```

Notes:
- On CachyOS, `install.sh` installs the official `noctalia-qs` binary package instead of building from AUR.
- Fan control in `noctalia-performance-mode` and `noctalia-game-mode` looks for an HP laptop `hwmon` named `hp` and skips it on other hardware.
- `.config/MangoHud/MangoHud.conf` pins `pci_dev=0000:01:00.0` (RTX 3050 laptop GPU). Edit or remove that line for other GPUs.

Feel free to use anything from this (or all of it) for whatever you want.

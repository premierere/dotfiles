# My MangoWM Rice

This is my setup on CachyOS (should also work on Arch with minor tweaks).

The configs are modular under `.config/mango/cfg/`, using the scroller layout by default, paired with a modified [Noctalia Shell](https://github.com/noctalia-dev/noctalia-shell) (Quickshell).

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

List of required software:
- CachyOS or Arch Linux
- mangowm (0.19+)
- xdg-desktop-portal-wlr
- xdg-desktop-portal-gtk
- noctalia-qs (official repo on CachyOS, or `noctalia-qs-legacy-v4` from AUR on plain Arch)
- swaylock
- grim
- slurp
- wl-clipboard
- cliphist
- brightnessctl
- playerctl
- pipewire
- wireplumber
- pavucontrol
- power-profiles-daemon
- wlr-randr
- imagemagick
- ffmpeg
- xdg-utils
- polkit
- kitty (default terminal), ghostty, alacritty
- fish
- fastfetch
- mangohud and lib32-mangohud
- scx-tools / scx-scheds and gamemode (optional, used by game mode)
- rsync, git
- fonts: Google Sans Flex (included in `fonts/`), ttf-jetbrains-mono-nerd, ttf-cascadia-code-nerd

Scripts included in `.local/bin/`:
- `mango-toggle-desktop`: peeks at the desktop by minimizing/restoring windows on the current tag
- `mango-screenshot`: region, full screen, or window screenshot saved to `~/Pictures/Screenshots` and copied to clipboard
- `mango-game-fullscreen-ws`: watches `mmsg watch all-clients` and moves fullscreen games to the nearest empty tag
- `noctalia-game-mode`: toggles a gaming override file (`.config/mango/cfg/gamemode.conf`), 144Hz monitor rule, tearing/no-blur/no-shadow rules, `scx_lavd` in gaming mode, `gamemoded`, and max fan speed
- `noctalia-performance-mode`: performance profile with max fan speed, max Intel iGPU / NVIDIA clocks, and `gamemoded`
- `noctalia-power-saving-mode`: drops CPU/iGPU/NVIDIA clocks, caps brightness, and applies power-saving sysfs tweaks
- `noctalia-brightness`: brightness wrapper that respects the power-saving brightness cap

Notes on hardware-specific bits:
- Fan control in `noctalia-performance-mode` and `noctalia-game-mode` targets an HP laptop `hwmon` node named `hp` (`pwm1_enable`). On other hardware it prints a warning and skips it.
- `.config/MangoHud/MangoHud.conf` pins `pci_dev=0000:01:00.0` (my RTX 3050 laptop GPU). Change or remove that line if your GPU is at a different PCI address.
- `.config/mango/cfg/gamemode.conf` sets `eDP-1` to `1920x1080@144`. Adjust it to match your monitor.

Install:
```bash
git clone -b mangowm https://github.com/premierere/dotfiles.git ~/dotfiles
cd ~/dotfiles
./install.sh
```

Other flags for `./restore.sh` (which `install.sh` symlinks to):
- `./restore.sh --skip-packages` (`-s`): only restore configs and fonts
- `./restore.sh --packages-only` (`-p`): only install packages and login manager
- `./restore.sh --login-manager=<name>`: pick one if none exists (`ly`, `sddm`, `gdm`, `tuigreet`, `lightdm`, `skip`)

The repo uses `__HOME__` placeholders in static config files and `restore.sh` replaces them with your `$HOME` when copying.

Backup local changes:
```bash
./backup.sh
./backup.sh --push
```

Note: other branch [`niri`](https://github.com/premierere/dotfiles/tree/niri) has the Niri version of this same setup.

Feel free to use anything from this (or all of it) for whatever you want.

Keybinds:
- Super + Space => Application launcher
- Super + M => Wallpaper selector
- Super + X => Session / power menu
- Super + Q => Close window
- Super + D => Peek desktop
- Super + Return => Open terminal (kitty)
- Super + B => Open default browser
- Super + E => Open file manager / home folder
- Super + S => Open default text editor
- Super + Alt + L => Lock screen (swaylock)
- Super + Alt + S => Toggle orca screen reader

- Super + O => Workspace overview (all)
- Super + Shift + O => Overview
- Alt + Tab / Alt + Shift + Tab => Window switcher (disabled while focused window is fullscreen)
- Super + Tab / Super + Shift + Tab => Workspace switcher

- Super + Arrows / H J K L => Focus window
- Super + Ctrl + Arrows / H J K L => Move / swap window
- Super + Shift + Arrows / H J K L => Focus monitor
- Super + Shift + Ctrl + Arrows / H J K L => Move window to monitor

- Super + Page_Down / Page_Up / U / I => Switch tag
- Super + Ctrl + Page_Down / Page_Up / U / I => Move window to tag
- Super + Mouse wheel => Switch tag
- Super + 1..9 => Switch to tag 1..9
- Super + Ctrl + 1..9 => Move window to tag 1..9

- Super + [ / ] or , / . => Stack window left / right (scroller)
- Super + R => Cycle column width preset
- Super + F => Toggle maximize
- Super + Shift + F => Toggle fullscreen
- Super + Ctrl + F => Set proportion to 1.0
- Super + T => Center window
- Super + - / = => Resize width
- Super + Shift + - / = => Resize height
- Super + V => Toggle floating
- Super + W => Switch layout

- Super + Shift + S => Screenshot region
- Ctrl + Print => Screenshot screen
- Alt + Print => Screenshot window

- Super + Shift + G => Toggle Game Mode
- Super + Shift + R => Reload MangoWM config
- Super + Shift + P => Toggle monitor sleep
- Super + Shift + E / Ctrl + Alt + Delete => Quit MangoWM

- Super + Left Mouse => Move window
- Super + Right Mouse => Resize window

- XF86Audio* => Volume / mute / media controls (wpctl / playerctl)
- XF86MonBrightnessUp / Down => Brightness (noctalia-brightness)

# My Niri Rice

This is my Niri setup on CachyOS (should also work on Arch with minor tweaks).

Paired with a modified [Noctalia Shell](https://github.com/noctalia-dev/noctalia-shell) (Quickshell).

Screenshots (shared Noctalia Shell UI, captured on MangoWM):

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
- niri
- xwayland-satellite
- noctalia-qs (official repo on CachyOS, or `noctalia-qs-legacy-v4` from AUR on plain Arch)
- swaylock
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
- `niri-toggle-desktop`: peeks at the desktop on the current workspace
- `niri-game-fullscreen-ws`: watches `niri msg -j event-stream` and moves fullscreen games to the nearest empty workspace
- `noctalia-game-mode`: toggles gaming overrides (`.config/niri/gamemode.kdl`), `scx_lavd` in gaming mode, `gamemoded`, and max fan speed
- `noctalia-performance-mode`: performance profile with max fan speed, max Intel iGPU / NVIDIA clocks, and `gamemoded`
- `noctalia-power-saving-mode`: drops CPU/iGPU/NVIDIA clocks, caps brightness, and applies power-saving sysfs tweaks
- `noctalia-brightness`: brightness wrapper that respects the power-saving brightness cap

Notes on hardware-specific bits:
- Fan control in `noctalia-performance-mode` and `noctalia-game-mode` targets an HP laptop `hwmon` node named `hp` (`pwm1_enable`). On other hardware it prints a warning and skips it.
- `.config/MangoHud/MangoHud.conf` pins `pci_dev=0000:01:00.0` (my RTX 3050 laptop GPU). Change or remove that line if your GPU is at a different PCI address.

Install:
```bash
git clone -b niri https://github.com/premierere/dotfiles.git ~/dotfiles
cd ~/dotfiles
./install.sh
```

Other flags for `./restore.sh` (which `install.sh` symlinks to):
- `./restore.sh --skip-packages` (`-s`): only restore configs and fonts
- `./restore.sh --packages-only` (`-p`): only install packages and login manager
- `./restore.sh --login-manager=<name>`: pick one if none exists (`ly`, `sddm`, `gdm`, `tuigreet`, `lightdm`, `skip`)

The repo uses `__HOME__` placeholders in static config files and `restore.sh` replaces them with your `$HOME` when copying.

Note: other branch [`mangowm`](https://github.com/premierere/dotfiles/tree/mangowm) has the MangoWM version of this same setup.

Feel free to use anything from this (or all of it) for whatever you want.

Keybinds (`Mod` = Super):
- Mod + Space => Application launcher
- Mod + M => Wallpaper selector
- Mod + X => Session / power menu
- Mod + Shift + / => Show hotkey overlay
- Mod + Q => Close window
- Mod + D => Peek desktop
- Mod + Return => Open terminal (kitty)
- Mod + B => Open default browser
- Mod + E => Open file manager / home folder
- Mod + S => Open default text editor
- Super + Alt + L => Lock screen (swaylock)
- Super + Alt + S => Toggle orca screen reader

- Mod + O => Toggle overview
- Alt + Tab / Alt + Shift + Tab => Window switcher (disabled while focused window is fullscreen)
- Mod + Tab / Mod + Shift + Tab => Workspace switcher

- Mod + Arrows / H J K L => Focus column / window
- Mod + Ctrl + Arrows / H J K L => Move column / window
- Mod + Home / End => First / last column
- Mod + Shift + Arrows / H J K L => Focus monitor
- Mod + Shift + Ctrl + Arrows / H J K L => Move column to monitor

- Mod + Page_Down / Page_Up / U / I => Switch workspace
- Mod + Ctrl + Page_Down / Page_Up / U / I => Move column to workspace
- Mod + Shift + Page_Down / Page_Up / U / I => Reorder workspace
- Mod + 1..9 => Switch to workspace 1..9
- Mod + Ctrl + 1..9 => Move column to workspace 1..9

- Mod + [ / ] => Consume or expel window
- Mod + , / . => Consume / expel window into column
- Mod + R / Shift + R / Ctrl + R => Column width / window height presets / reset height
- Mod + F => Maximize column
- Mod + Shift + F => Fullscreen window
- Mod + Ctrl + F => Expand column to available width
- Mod + T => Center column
- Mod + Ctrl + C => Center visible columns
- Mod + - / = => Resize column width
- Mod + Shift + - / = => Resize window height
- Mod + V => Toggle floating
- Mod + Shift + V => Switch focus between floating and tiling
- Mod + W => Toggle tabbed column

- Mod + Shift + S => Screenshot region
- Ctrl + Print => Screenshot screen
- Alt + Print => Screenshot window

- Mod + Escape => Toggle keyboard shortcuts inhibit
- Mod + Shift + G => Toggle Game Mode
- Mod + Shift + P => Power off monitors
- Mod + Shift + E / Ctrl + Alt + Delete => Quit Niri

- XF86Audio* => Volume / mute / media controls (wpctl / playerctl)
- XF86MonBrightnessUp / Down => Brightness (noctalia-brightness)

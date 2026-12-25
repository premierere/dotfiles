# Dotfiles (MangoWM + Noctalia Rice)

MangoWM port of the CachyOS / Arch + Niri + Noctalia Shell + Ghostty rice, preserving the same UI, custom Noctalia Shell modules, visual effects, and keybinding workflow with a native MangoWM 0.19+ (`mmsg` JSON IPC + `scroller` layout) backend.

## 🖥️ System & Components

- **Compositor:** [MangoWM](https://github.com/DreamMaoMao/mango) (Wayland compositor configured with `scroller` layout, vertical tag animations, blur, shadows, and rounded corners)
- **Bar & Shell:** [Noctalia Shell](https://github.com/noctalia-dev/noctalia-shell) (Quickshell-based custom fork)
  - Native MangoWM 0.19+ backend (`Services/Compositor/MangoService.qml`) via `mmsg watch/get/dispatch`
  - Custom Lunar Calendar (Âm lịch Việt Nam)
  - Weather widget with location & centered layout
  - Custom Top Pill OSD (`WorkspaceFocusOSD`)
  - Bottom Screen Hot Corners (`Mod+D` peek desktop & `Mod+Space` launcher)
  - Unified Power Modes (`noctalia-performance-mode`, `noctalia-power-saving-mode` with `wlr-randr` refresh-rate switching, `noctalia-brightness`)
- **Terminals:** [Ghostty](https://ghostty.org/) (default), [Kitty](https://sw.kovidgoyal.net/kitty/), [Alacritty](https://alacritty.org/)
- **Shell:** Fish
- **Fonts:** Google Sans Flex, JetBrainsMono Nerd Font, Cascadia Code Nerd Font
- **Input Method:** Fcitx5 (Ngó Sen)
- **System Fetch:** Fastfetch

## 📁 Repository Structure

```
.
├── .config/
│   ├── mango/             # Modular MangoWM config (scroller layout, keybinds, rules, animations, noctalia.conf)
│   ├── xdg-desktop-portal/# mango-portals.conf (wlr + gtk portals)
│   ├── noctalia/          # Noctalia settings, colors, plugins (mango template enabled)
│   ├── ghostty/           # Ghostty terminal config, shaders, themes
│   ├── kitty/             # Kitty terminal config & themes
│   ├── alacritty/         # Alacritty configuration
│   ├── fish/              # Fish shell configuration
│   ├── fastfetch/         # Fastfetch configuration & ASCII art
│   ├── fontconfig/        # Font rules (Google Sans Flex fallback)
│   ├── gtk-3.0/           # GTK 3 theme settings
│   ├── gtk-4.0/           # GTK 4 theme settings
│   ├── fcitx5/            # Vietnamese IME configuration
│   ├── MangoHud/          # Gaming overlay configuration
│   └── environment.d/     # Default environment (TERMINAL=ghostty)
├── quickshell/
│   └── noctalia-shell/    # Custom Noctalia Shell source with native MangoWM 0.19+ IPC & template support
├── pictures/
│   └── Wallpapers/        # Curated desktop wallpapers
├── fonts/
│   └── GoogleSansFlex.ttf # Google Sans Flex variable font
├── .local/
│   └── bin/               # mango-toggle-desktop & power/brightness scripts
├── packages.txt           # Required Pacman & AUR packages
├── install.sh             # Symlink to restore.sh
├── restore.sh             # Install packages, fonts & deploy configs
├── backup.sh              # Sync current system configs into this repo
└── README.md
```

## 🚀 Usage

### 1. Fresh Install / Full Setup (Packages + Configs)
```bash
./install.sh
# or ./restore.sh
```

**Options:**
- `./restore.sh`: Full installation (checks/installs packages, auto-detects or lets you choose a login manager if missing, restores fonts & configs).
- `./restore.sh --skip-packages` (or `-s`): Restore configs and fonts without checking packages or login manager.
- `./restore.sh --packages-only` (or `-p`): Only install required packages and login manager.
- `./restore.sh --login-manager=<name>`: Pre-select login manager if none exists (`ly`, `sddm`, `gdm`, `tuigreet`, `lightdm`, `skip`).

### 2. Backup updates
```bash
./backup.sh
# or commit & push:
./backup.sh --push
```

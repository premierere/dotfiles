# Dotfiles (Personal Rice Backup)

Private backup repository for my Linux rice configuration (CachyOS / Arch + Niri + Noctalia Shell + Ghostty).

## 🖥️ System & Components

- **Compositor:** [Niri](https://github.com/YaLTeR/niri) (Scrollable-tiling Wayland compositor)
- **Bar & Shell:** [Noctalia Shell](https://github.com/noctalia-dev/noctalia-shell) (Quickshell-based)
  - Custom Lunar Calendar (Âm lịch Việt Nam)
  - Weather widget with location & centered layout
  - Weather icon & temp on bar (matching status icons)
  - Custom Top Pill OSD (workspace & focused app switch indicator)
  - Application icons in notification popups and notification history
- **Terminals:**
  - [Ghostty](https://ghostty.org/) (Default terminal)
  - [Kitty](https://sw.kovidgoyal.net/kitty/)
  - [Alacritty](https://alacritty.org/)
- **Shell:** Fish
- **Fonts:** Google Sans Flex, JetBrainsMono Nerd Font
- **Input Method:** Fcitx5 (Bamboo / Ngó Sen)
- **System Fetch:** Fastfetch

## 📁 Repository Structure

```
.
├── .config/
│   ├── niri/          # Niri keybindings, window rules, layout
│   ├── noctalia/      # Noctalia settings, colors, plugins
│   ├── ghostty/       # Ghostty terminal config, shaders, themes
│   ├── kitty/         # Kitty terminal config & themes
│   ├── alacritty/     # Alacritty configuration
│   ├── fish/          # Fish shell configuration
│   ├── fastfetch/     # Fastfetch configuration & ASCII art
│   ├── fontconfig/    # Font rules (Google Sans Flex fallback)
│   ├── gtk-3.0/       # GTK 3 theme settings
│   ├── gtk-4.0/       # GTK 4 theme settings
│   ├── fcitx5/        # Vietnamese IME configuration
│   ├── MangoHud/      # Gaming overlay configuration
│   └── environment.d/ # Default environment (TERMINAL=ghostty)
├── quickshell/
│   └── noctalia-shell/ # Complete custom Noctalia Shell source
├── pictures/
│   └── Wallpapers/    # Curated desktop wallpapers
├── fonts/
│   └── GoogleSansFlex.ttf # Google Sans Flex variable font
├── .local/
│   └── bin/           # Performance scripts
├── packages.txt       # Full list of required Pacman & AUR packages
├── install.sh         # Symlink to restore.sh
├── restore.sh         # Install packages, fonts & deploy configs
├── backup.sh          # Sync current system configs into this repo
└── README.md
```

## 🚀 Usage

### 1. Fresh Install / Full Setup (Packages + Configs)
To install all required packages (Pacman & AUR), install fonts, and deploy all dotfiles on a fresh machine:
```bash
./install.sh
# or ./restore.sh
```

**Options:**
- `./restore.sh`: Full installation (checks/installs packages, auto-detects or lets you choose a login manager if missing, restores fonts & configs).
- `./restore.sh --skip-packages` (or `-s`): Restore configs and fonts without checking packages or login manager.
- `./restore.sh --packages-only` (or `-p`): Only install required packages and login manager.
- `./restore.sh --login-manager=<name>`: Pre-select login manager if none is installed (`ly`, `sddm`, `gdm`, `tuigreet`, `lightdm`, `skip`).

### 2. Backup updates
To sync all current machine configurations into this repo:
```bash
./backup.sh
```

To backup, commit, and push directly to GitHub in one command:
```bash
./backup.sh --push
```

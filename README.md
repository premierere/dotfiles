# Dotfiles (Personal Rice Backup)

Private backup repository for my Linux rice configuration (CachyOS + Niri + Noctalia Shell + Ghostty).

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
- **Input Method:** Fcitx5 (Bamboo Vietnamese)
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
├── .local/
│   └── bin/           # Performance scripts
├── backup.sh          # Sync current system configs into this repo
├── restore.sh         # Deploy configs back to system
└── README.md
```

## 🚀 Usage

### 1. Backup updates
To pull all current machine configurations into this repo:
```bash
./backup.sh
```

To backup, commit and push directly to GitHub in one command:
```bash
./backup.sh --push
```

### 2. Restore onto a machine
To restore configurations from this repository onto your machine:
```bash
./restore.sh
```

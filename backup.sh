#!/usr/bin/env bash
set -e

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_DIR="$HOME/.config"

echo "=== Backing up rice configurations into $DOTFILES_DIR ==="

mkdir -p "$DOTFILES_DIR/.config"

sync_dir() {
    local src="$1"
    local dest="$2"
    if [ -e "$src" ]; then
        echo "Syncing $src -> $dest"
        mkdir -p "$dest"
        rsync -av --delete \
            --exclude "*.bak" \
            --exclude "*.bak_*" \
            --exclude "*.log" \
            --exclude ".git" \
            --exclude "fish_variables" \
            --exclude "__pycache__" \
            --exclude "*.pyc" \
            "$src/" "$dest/"
    fi
}

sync_file() {
    local src="$1"
    local dest="$2"
    if [ -f "$src" ]; then
        echo "Syncing $src -> $dest"
        mkdir -p "$(dirname "$dest")"
        cp -p "$src" "$dest"
    fi
}

# 1. ~/.config folders
sync_dir "$CONFIG_DIR/mango" "$DOTFILES_DIR/.config/mango"
sync_dir "$CONFIG_DIR/noctalia" "$DOTFILES_DIR/.config/noctalia"
sync_dir "$CONFIG_DIR/ghostty" "$DOTFILES_DIR/.config/ghostty"
sync_dir "$CONFIG_DIR/kitty" "$DOTFILES_DIR/.config/kitty"
sync_dir "$CONFIG_DIR/alacritty" "$DOTFILES_DIR/.config/alacritty"
sync_dir "$CONFIG_DIR/fastfetch" "$DOTFILES_DIR/.config/fastfetch"
sync_dir "$CONFIG_DIR/fontconfig" "$DOTFILES_DIR/.config/fontconfig"
sync_dir "$CONFIG_DIR/gtk-3.0" "$DOTFILES_DIR/.config/gtk-3.0"
sync_dir "$CONFIG_DIR/gtk-4.0" "$DOTFILES_DIR/.config/gtk-4.0"
sync_dir "$CONFIG_DIR/fcitx5" "$DOTFILES_DIR/.config/fcitx5"
sync_dir "$CONFIG_DIR/MangoHud" "$DOTFILES_DIR/.config/MangoHud"
sync_dir "$CONFIG_DIR/environment.d" "$DOTFILES_DIR/.config/environment.d"

# Files in ~/.config
sync_file "$CONFIG_DIR/fish/config.fish" "$DOTFILES_DIR/.config/fish/config.fish"
sync_file "$CONFIG_DIR/mimeapps.list" "$DOTFILES_DIR/.config/mimeapps.list"
sync_file "$CONFIG_DIR/xdg-desktop-portal/mango-portals.conf" "$DOTFILES_DIR/.config/xdg-desktop-portal/mango-portals.conf"

# 2. Local scripts
mkdir -p "$DOTFILES_DIR/.local/bin"
for script in noctalia-performance-mode noctalia-power-saving-mode noctalia-brightness mango-toggle-desktop mango-screenshot; do
    if [ -f "$HOME/.local/bin/$script" ]; then
        cp -p "$HOME/.local/bin/$script" "$DOTFILES_DIR/.local/bin/"
    fi
done

# 2.5 Fonts
if [ -f "/usr/local/share/fonts/TTF/GoogleSansFlex.ttf" ]; then
    mkdir -p "$DOTFILES_DIR/fonts"
    cp -p "/usr/local/share/fonts/TTF/GoogleSansFlex.ttf" "$DOTFILES_DIR/fonts/"
fi

# 3. Wallpapers
if [ -d "$HOME/Pictures/Wallpapers" ]; then
    echo "Syncing Wallpapers..."
    mkdir -p "$DOTFILES_DIR/pictures/Wallpapers"
    rsync -av --delete "$HOME/Pictures/Wallpapers/" "$DOTFILES_DIR/pictures/Wallpapers/"
fi

# 4. Custom Noctalia Shell (including custom OSD, lunar calendar, weather, notification icons)
if [ -d "/etc/xdg/quickshell/noctalia-shell" ]; then
    echo "Syncing custom Noctalia Shell (/etc/xdg/quickshell/noctalia-shell)..."
    mkdir -p "$DOTFILES_DIR/quickshell/noctalia-shell"
    rsync -av --delete \
        --exclude ".git" \
        --exclude "*.bak" \
        --exclude "*.bak_*" \
        --exclude "__pycache__" \
        --exclude "*.pyc" \
        "/etc/xdg/quickshell/noctalia-shell/" "$DOTFILES_DIR/quickshell/noctalia-shell/"
fi

echo "=== Backup completed successfully ==="

# Optional Git commit & push
if [ "$1" == "--push" ] || [ "$1" == "-p" ]; then
    cd "$DOTFILES_DIR"
    git add -A
    if git diff --staged --quiet; then
        echo "No changes to commit."
    else
        COMMIT_MSG="Update dotfiles: $(date '+%Y-%m-%d %H:%M:%S')"
        git commit -m "$COMMIT_MSG"
        echo "Pushing to remote..."
        CURRENT_BRANCH="$(git branch --show-current)"
        git push origin "${CURRENT_BRANCH:-mangowm}"
        echo "Pushed to GitHub!"
    fi
fi

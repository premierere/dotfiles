#!/usr/bin/env bash
set -e

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_DIR="$HOME/.config"

echo "=== Restoring rice configurations from $DOTFILES_DIR ==="

# 1. Restore ~/.config
if [ -d "$DOTFILES_DIR/.config" ]; then
    echo "Restoring ~/.config..."
    mkdir -p "$CONFIG_DIR"
    rsync -av "$DOTFILES_DIR/.config/" "$CONFIG_DIR/"
fi

# 2. Restore ~/.local/bin
if [ -d "$DOTFILES_DIR/.local/bin" ]; then
    echo "Restoring ~/.local/bin..."
    mkdir -p "$HOME/.local/bin"
    cp -p "$DOTFILES_DIR/.local/bin/"* "$HOME/.local/bin/"
    chmod +x "$HOME/.local/bin/"*
fi

# 3. Restore Wallpapers
if [ -d "$DOTFILES_DIR/pictures/Wallpapers" ]; then
    echo "Restoring Wallpapers..."
    mkdir -p "$HOME/Pictures/Wallpapers"
    rsync -av "$DOTFILES_DIR/pictures/Wallpapers/" "$HOME/Pictures/Wallpapers/"
fi

# 4. Restore custom Noctalia Shell
if [ -d "$DOTFILES_DIR/quickshell/noctalia-shell" ]; then
    echo "Restoring Noctalia Shell to /etc/xdg/quickshell/noctalia-shell (requires sudo)..."
    sudo mkdir -p "/etc/xdg/quickshell/noctalia-shell"
    sudo rsync -av "$DOTFILES_DIR/quickshell/noctalia-shell/" "/etc/xdg/quickshell/noctalia-shell/"
fi

echo "=== Restore completed! Please reload your shell or restart your session ==="

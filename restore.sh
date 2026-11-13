#!/usr/bin/env bash
set -e

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_DIR="$HOME/.config"

SUDO=""
if [ "$(id -u)" -ne 0 ]; then
    if command -v sudo &>/dev/null; then
        SUDO="sudo"
    fi
fi

PACMAN_PKGS=(
    niri
    xwayland-satellite
    swaylock
    wl-clipboard
    cliphist
    brightnessctl
    playerctl
    wireplumber
    pipewire
    pavucontrol
    power-profiles-daemon
    wlr-randr
    imagemagick
    ffmpeg
    xdg-utils
    polkit
    ghostty
    kitty
    alacritty
    fish
    fastfetch
    mangohud
    lib32-mangohud
    rsync
    git
    fcitx5
    fcitx5-configtool
    fcitx5-gtk
    fcitx5-qt
    ttf-jetbrains-mono-nerd
    ttf-cascadia-code-nerd
)

AUR_PKGS=(
    noctalia-qs-legacy-v4
    noctalia-legacy-v4
)

SKIP_PACKAGES=false
PACKAGES_ONLY=false

for arg in "$@"; do
    case "$arg" in
        --skip-packages|-s)
            SKIP_PACKAGES=true
            ;;
        --packages-only|-p)
            PACKAGES_ONLY=true
            ;;
        --help|-h)
            echo "Usage: ./restore.sh [options]"
            echo "Options:"
            echo "  (none)              Install missing packages and restore all configurations"
            echo "  --skip-packages, -s Only restore configurations (skip package installation)"
            echo "  --packages-only, -p Only install required packages"
            echo "  --help, -h          Show this help message"
            exit 0
            ;;
    esac
done

install_packages() {
    echo "=== 1. Checking & Installing Required Packages ==="

    local aur_helper=""
    if command -v paru &>/dev/null; then
        aur_helper="paru"
    elif command -v yay &>/dev/null; then
        aur_helper="yay"
    fi

    # 1. Official repo packages
    local to_install=()
    for pkg in "${PACMAN_PKGS[@]}"; do
        if ! pacman -Qi "$pkg" &>/dev/null; then
            to_install+=("$pkg")
        fi
    done

    if [ ${#to_install[@]} -gt 0 ]; then
        echo "Installing missing official packages: ${to_install[*]}"
        if [ -n "$aur_helper" ]; then
            "$aur_helper" -S --needed --noconfirm "${to_install[@]}"
        else
            $SUDO pacman -S --needed --noconfirm "${to_install[@]}"
        fi
    else
        echo "✓ All official repository packages are already installed."
    fi

    # 2. AUR packages
    local aur_to_install=()
    for pkg in "${AUR_PKGS[@]}"; do
        if ! pacman -Qi "$pkg" &>/dev/null; then
            aur_to_install+=("$pkg")
        fi
    done

    if [ ${#aur_to_install[@]} -gt 0 ]; then
        # If no AUR helper is available and not running as root, try installing paru-bin
        if [ -z "$aur_helper" ] && [ "$(id -u)" -ne 0 ]; then
            echo "No AUR helper found. Attempting to install paru-bin..."
            $SUDO pacman -S --needed --noconfirm base-devel git
            local tmp_paru=$(mktemp -d)
            if git clone https://aur.archlinux.org/paru-bin.git "$tmp_paru/paru-bin"; then
                (cd "$tmp_paru/paru-bin" && makepkg -si --noconfirm) || true
                rm -rf "$tmp_paru"
                if command -v paru &>/dev/null; then
                    aur_helper="paru"
                fi
            fi
        fi

        if [ -n "$aur_helper" ]; then
            echo "Installing missing AUR packages: ${aur_to_install[*]}"
            "$aur_helper" -S --needed --noconfirm "${aur_to_install[@]}"
        else
            echo "⚠️ WARNING: Missing AUR packages: ${aur_to_install[*]}"
            echo "Please install an AUR helper (paru or yay) and run: paru -S --needed ${aur_to_install[*]}"
        fi
    else
        echo "✓ All AUR packages are already installed."
    fi
}

install_fonts() {
    echo "=== Installing Fonts ==="
    mkdir -p "$HOME/.local/share/fonts/TTF"
    if [ -f "$DOTFILES_DIR/fonts/GoogleSansFlex.ttf" ]; then
        cp -p "$DOTFILES_DIR/fonts/GoogleSansFlex.ttf" "$HOME/.local/share/fonts/TTF/"
        if [ -n "$SUDO" ] && $SUDO -n true 2>/dev/null; then
            $SUDO mkdir -p /usr/local/share/fonts/TTF
            $SUDO cp -p "$DOTFILES_DIR/fonts/GoogleSansFlex.ttf" /usr/local/share/fonts/TTF/
        elif [ "$(id -u)" -eq 0 ]; then
            mkdir -p /usr/local/share/fonts/TTF
            cp -p "$DOTFILES_DIR/fonts/GoogleSansFlex.ttf" /usr/local/share/fonts/TTF/
        fi
    fi
    fc-cache -f "$HOME/.local/share/fonts" 2>/dev/null || true
    echo "✓ Fonts installed and cache updated."
}

restore_configs() {
    echo "=== 2. Restoring Configurations from $DOTFILES_DIR ==="

    # Restore ~/.config
    if [ -d "$DOTFILES_DIR/.config" ]; then
        echo "Restoring ~/.config..."
        mkdir -p "$CONFIG_DIR"
        rsync -av "$DOTFILES_DIR/.config/" "$CONFIG_DIR/"
    fi

    # Restore ~/.local/bin
    if [ -d "$DOTFILES_DIR/.local/bin" ]; then
        echo "Restoring ~/.local/bin..."
        mkdir -p "$HOME/.local/bin"
        for f in "$DOTFILES_DIR/.local/bin/"*; do
            if [ -f "$f" ]; then
                local bname=$(basename "$f")
                cp -p "$f" "$HOME/.local/bin/$bname"
                chmod +x "$HOME/.local/bin/$bname"
            fi
        done
    fi

    # Restore Wallpapers
    if [ -d "$DOTFILES_DIR/pictures/Wallpapers" ]; then
        echo "Restoring Wallpapers..."
        mkdir -p "$HOME/Pictures/Wallpapers"
        rsync -av "$DOTFILES_DIR/pictures/Wallpapers/" "$HOME/Pictures/Wallpapers/"
    fi

    # Restore custom Noctalia Shell
    if [ -d "$DOTFILES_DIR/quickshell/noctalia-shell" ]; then
        echo "Restoring Noctalia Shell to /etc/xdg/quickshell/noctalia-shell..."
        $SUDO mkdir -p "/etc/xdg/quickshell/noctalia-shell"
        $SUDO rsync -av "$DOTFILES_DIR/quickshell/noctalia-shell/" "/etc/xdg/quickshell/noctalia-shell/"
    fi

    install_fonts
}

if [ "$PACKAGES_ONLY" = true ]; then
    install_packages
    exit 0
fi

if [ "$SKIP_PACKAGES" = false ]; then
    install_packages
fi

restore_configs

echo ""
echo "=========================================================="
echo "🎉 Setup & Restore completed successfully!"
echo "Please reload your shell or restart your session."
echo "=========================================================="

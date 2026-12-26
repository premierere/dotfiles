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
    mangowm
    xdg-desktop-portal-wlr
    xdg-desktop-portal-gtk
    swaylock
    grim
    slurp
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
    ttf-jetbrains-mono-nerd
    ttf-cascadia-code-nerd
)

AUR_PKGS=()
if ! command -v qs &>/dev/null; then
    if pacman -Si noctalia-qs &>/dev/null; then
        PACMAN_PKGS+=(noctalia-qs)
    else
        AUR_PKGS+=(noctalia-qs-legacy-v4)
    fi
fi

SKIP_PACKAGES=false
PACKAGES_ONLY=false
LOGIN_MANAGER_CHOICE=""

for arg in "$@"; do
    case "$arg" in
        --skip-packages|-s)
            SKIP_PACKAGES=true
            ;;
        --packages-only|-p)
            PACKAGES_ONLY=true
            ;;
        --login-manager=*)
            LOGIN_MANAGER_CHOICE="${arg#*=}"
            ;;
        --help|-h)
            echo "Usage: ./restore.sh [options]"
            echo "Options:"
            echo "  (none)                  Install missing packages, setup login manager if absent, and restore configs"
            echo "  --skip-packages, -s     Only restore configurations (skip package & login manager installation)"
            echo "  --packages-only, -p     Only install required packages and login manager"
            echo "  --login-manager=<name>  Pre-select login manager if none exists (ly|sddm|gdm|tuigreet|lightdm|skip)"
            echo "  --help, -h              Show this help message"
            exit 0
            ;;
    esac
done

get_aur_helper() {
    [ "$(id -u)" -eq 0 ] && return 0
    if command -v paru &>/dev/null; then
        echo "paru"
    elif command -v yay &>/dev/null; then
        echo "yay"
    fi
}

install_repo_packages() {
    local aur_helper
    aur_helper="$(get_aur_helper)"
    if [ -n "$aur_helper" ]; then
        "$aur_helper" -S --needed --noconfirm "$@"
    else
        $SUDO pacman -S --needed --noconfirm "$@"
    fi
}

install_packages() {
    echo "=== 1. Checking & Installing Required Packages ==="

    local aur_helper
    aur_helper="$(get_aur_helper)"

    # 1. Official repo packages
    local to_install=()
    for pkg in "${PACMAN_PKGS[@]}"; do
        if ! pacman -Qi "$pkg" &>/dev/null; then
            to_install+=("$pkg")
        fi
    done

    if [ ${#to_install[@]} -gt 0 ]; then
        echo "Installing missing official packages: ${to_install[*]}"
        install_repo_packages "${to_install[@]}"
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
                aur_helper="$(get_aur_helper)"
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

detect_login_manager() {
    # 1. Check active/enabled systemd display manager units first
    if [ -L /etc/systemd/system/display-manager.service ]; then
        local target
        target="$(basename "$(readlink -f /etc/systemd/system/display-manager.service)" .service)"
        echo "$target"
        return 0
    fi

    local dm_units=(
        gdm.service
        sddm.service
        lightdm.service
        greetd.service
        plasmalogin.service
        ly.service
        ly@tty1.service
        ly@tty2.service
        lxdm.service
        cosmic-greeter.service
        lemurs.service
        emptty.service
    )
    local unit
    for unit in "${dm_units[@]}"; do
        if systemctl is-enabled "$unit" &>/dev/null; then
            echo "${unit%.service}"
            return 0
        fi
    done

    # 2. Fall back to installed login manager packages (e.g., gdm, sddm, ly, greetd, ...)
    local dm_pkgs=(
        gdm
        sddm
        plasma-login-manager
        lightdm
        ly
        greetd
        cosmic-greeter
        lxdm
        lemurs
        emptty
        slim
        xdm
    )
    local pkg
    for pkg in "${dm_pkgs[@]}"; do
        if pacman -Qq "$pkg" &>/dev/null; then
            echo "$pkg"
            return 0
        fi
    done

    return 1
}

configure_greetd_tuigreet() {
    if [ -f /etc/greetd/config.toml ] && [ ! -f /etc/greetd/config.toml.bak ]; then
        $SUDO cp -p /etc/greetd/config.toml /etc/greetd/config.toml.bak
    fi
    $SUDO mkdir -p /etc/greetd
    $SUDO tee /etc/greetd/config.toml >/dev/null <<'GREETD_EOF'
[terminal]
vt = 1

[default_session]
command = "tuigreet --time --remember --cmd mango"
user = "greeter"
GREETD_EOF
}

setup_login_manager() {
    echo "=== Checking Login Manager ==="
    local detected_dm
    if detected_dm="$(detect_login_manager)"; then
        echo "✓ Detected existing login manager ($detected_dm). Skipping installation."
        return 0
    fi

    local choice="$LOGIN_MANAGER_CHOICE"
    if [ -z "$choice" ]; then
        if [ ! -t 0 ]; then
            echo "⚠️ No login manager detected and no interactive TTY available. Skipping."
            echo "   Re-run interactively or pass --login-manager=<ly|sddm|gdm|tuigreet|lightdm|skip>."
            return 0
        fi

        echo "No login manager detected on this system."
        echo "Choose a login manager to install and enable for MangoWM:"
        echo "  1) ly                - Lightweight TUI login manager (fast, minimal) [Recommended]"
        echo "  2) sddm              - Qt/QML graphical display manager"
        echo "  3) gdm               - GNOME Display Manager"
        echo "  4) greetd + tuigreet - Console greeter pre-configured for mango"
        echo "  5) lightdm           - Lightweight GTK display manager"
        echo "  6) Skip              - Launch MangoWM manually from TTY using 'mango'"
        printf "Enter choice [1-6] (default: 1): "
        read -r choice || choice=""
        choice="${choice:-1}"
    fi

    case "$choice" in
        1|ly)
            echo "Installing and enabling ly..."
            install_repo_packages ly
            $SUDO systemctl disable getty@tty2.service 2>/dev/null || true
            $SUDO systemctl enable ly@tty2.service
            echo "✓ ly enabled on tty2 (ly@tty2.service)."
            ;;
        2|sddm)
            echo "Installing and enabling sddm..."
            install_repo_packages sddm
            $SUDO systemctl enable sddm.service
            echo "✓ sddm enabled (sddm.service)."
            ;;
        3|gdm)
            echo "Installing and enabling gdm..."
            install_repo_packages gdm
            $SUDO systemctl enable gdm.service
            echo "✓ gdm enabled (gdm.service)."
            ;;
        4|tuigreet|greetd)
            echo "Installing and configuring greetd + greetd-tuigreet..."
            install_repo_packages greetd greetd-tuigreet
            configure_greetd_tuigreet
            $SUDO systemctl enable greetd.service
            echo "✓ greetd + tuigreet enabled (greetd.service)."
            ;;
        5|lightdm)
            echo "Installing and enabling lightdm..."
            install_repo_packages lightdm lightdm-gtk-greeter
            $SUDO systemctl enable lightdm.service
            echo "✓ lightdm enabled (lightdm.service)."
            ;;
        6|skip|Skip|none|no|n)
            echo "Skipping login manager installation. After reboot/login on TTY, run 'mango'."
            ;;
        *)
            echo "⚠️ Unrecognized choice '$choice'; skipping login manager installation."
            ;;
    esac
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
        # Expand __HOME__ placeholders to current user's home directory
        grep -rl "__HOME__" "$CONFIG_DIR" 2>/dev/null | xargs -r sed -i "s|__HOME__|$HOME|g"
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

    # Ensure system-wide wrappers required by MangoWM startup & keybinds are on PATH
    if [ ! -e /usr/local/bin/noctalia-shell ] || grep -q 'qs -c noctalia-shell' /usr/local/bin/noctalia-shell 2>/dev/null; then
        echo "Installing /usr/local/bin/noctalia-shell wrapper..."
        printf '#!/bin/sh\nexec qs -c noctalia-shell "$@"\n' | $SUDO tee /usr/local/bin/noctalia-shell >/dev/null
        $SUDO chmod +x /usr/local/bin/noctalia-shell
    fi
    if [ -x "$HOME/.local/bin/mango-toggle-desktop" ] && [ ! -e /usr/local/bin/mango-toggle-desktop ]; then
        $SUDO ln -sf "$HOME/.local/bin/mango-toggle-desktop" /usr/local/bin/mango-toggle-desktop
    fi
    if [ -x "$HOME/.local/bin/mango-screenshot" ] && [ ! -e /usr/local/bin/mango-screenshot ]; then
        $SUDO ln -sf "$HOME/.local/bin/mango-screenshot" /usr/local/bin/mango-screenshot
    fi

    install_fonts
}

if [ "$PACKAGES_ONLY" = true ]; then
    install_packages
    setup_login_manager
    exit 0
fi

if [ "$SKIP_PACKAGES" = false ]; then
    install_packages
    setup_login_manager
fi

restore_configs

echo ""
echo "=========================================================="
echo "🎉 Setup & Restore completed successfully!"
echo "Please reload your shell or restart your session."
echo "=========================================================="

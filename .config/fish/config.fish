source /usr/share/cachyos-fish-config/cachyos-config.fish

# overwrite greeting
# potentially disabling fastfetch
#function fish_greeting
#    # smth smth
#end

# opencode
fish_add_path /home/premierere/.opencode/bin

# homebrew
if test -x /home/linuxbrew/.linuxbrew/bin/brew
    eval "$(/home/linuxbrew/.linuxbrew/bin/brew shellenv fish)"
end

# default editor
set -gx EDITOR nvim
set -gx VISUAL nvim
set -gx TERMINAL ghostty


# Added by Antigravity CLI installer
set -gx PATH "/home/premierere/.local/bin" $PATH

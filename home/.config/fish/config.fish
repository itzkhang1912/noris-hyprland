# ~/.config/fish/config.fish

# Local binaries
fish_add_path --prepend $HOME/.local/bin

# Colors (command bypasses the wrapper, no recursion)
function ls; command ls --color=auto $argv; end
function grep; command grep --color=auto $argv; end

# Prompt
if type -q starship
    starship init fish | source
end

# Package manager shortcuts
if type -q pacman
    alias update='sudo pacman -Syu'
    alias install='sudo pacman -S'
    alias uninstall='sudo pacman -Rns'
    alias list-package='pacman -Qe'
else if type -q apt-get
    alias update='sudo apt-get update && sudo apt-get upgrade'
    alias install='sudo apt-get install'
    alias uninstall='sudo apt-get remove'
    alias list-package='apt-mark showmanual'
else if type -q dnf
    alias update='sudo dnf upgrade --refresh'
    alias install='sudo dnf install'
    alias uninstall='sudo dnf remove'
    alias list-package='dnf list installed'
else if type -q xbps-install
    alias update='sudo xbps-install -Su'
    alias install='sudo xbps-install'
    alias uninstall='sudo xbps-remove -R'
    alias list-package='xbps-query -l'
end

# Window manager
alias reload='hyprctl reload'

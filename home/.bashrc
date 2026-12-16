#
# ~/.bashrc
#

# Local binaries
export PATH="$HOME/.local/bin:$PATH"

# If not running interactively, don't do anything
[[ $- != *i* ]] && return

# Colors
alias ls='ls --color=auto'
alias grep='grep --color=auto'

# History: no duplicates, no space-prefixed commands, append across shells
HISTCONTROL=ignoreboth
HISTSIZE=10000
HISTFILESIZE=20000
shopt -s histappend checkwinsize

# Prompt
if command -v starship >/dev/null 2>&1; then
    eval "$(starship init bash)"
fi

# Package manager shortcuts
if command -v pacman >/dev/null 2>&1; then
    alias update='sudo pacman -Syu'
    alias install='sudo pacman -S'
    alias uninstall='sudo pacman -Rns'
    alias list-package='pacman -Qe'
elif command -v apt-get >/dev/null 2>&1; then
    alias update='sudo apt-get update && sudo apt-get upgrade'
    alias install='sudo apt-get install'
    alias uninstall='sudo apt-get remove'
    alias list-package='apt-mark showmanual'
elif command -v dnf >/dev/null 2>&1; then
    alias update='sudo dnf upgrade --refresh'
    alias install='sudo dnf install'
    alias uninstall='sudo dnf remove'
    alias list-package='dnf list installed'
elif command -v xbps-install >/dev/null 2>&1; then
    alias update='sudo xbps-install -Su'
    alias install='sudo xbps-install'
    alias uninstall='sudo xbps-remove -R'
    alias list-package='xbps-query -l'
fi

# Window manager
alias reload='hyprctl reload'

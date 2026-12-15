# ~/.zshrc

# Local binaries
export PATH="$HOME/.local/bin:$PATH"

# Colors
alias ls='ls --color=auto'
alias grep='grep --color=auto'

# History
HISTFILE=~/.zsh_history
HISTSIZE=10000
SAVEHIST=20000
setopt hist_ignore_dups share_history

# Prompt
if (( $+commands[starship] )); then
    eval "$(starship init zsh)"
fi

# Package manager shortcuts
if (( $+commands[pacman] )); then
    alias update='sudo pacman -Syu'
    alias install='sudo pacman -S'
    alias uninstall='sudo pacman -Rns'
    alias list-package='pacman -Qe'
elif (( $+commands[apt-get] )); then
    alias update='sudo apt-get update && sudo apt-get upgrade'
    alias install='sudo apt-get install'
    alias uninstall='sudo apt-get remove'
    alias list-package='apt-mark showmanual'
elif (( $+commands[dnf] )); then
    alias update='sudo dnf upgrade --refresh'
    alias install='sudo dnf install'
    alias uninstall='sudo dnf remove'
    alias list-package='dnf list installed'
elif (( $+commands[xbps-install] )); then
    alias update='sudo xbps-install -Su'
    alias install='sudo xbps-install'
    alias uninstall='sudo xbps-remove -R'
    alias list-package='xbps-query -l'
fi

# Window manager
alias reload='hyprctl reload'

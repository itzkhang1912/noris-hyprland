#
# ~/.bashrc
#

# Added by Antigravity CLI installer
export PATH="$HOME/.local/bin:$PATH"

# If not running interactively, don't do anything
[[ $- != *i* ]] && return

alias ls='ls --color=auto'
alias grep='grep --color=auto'

# History: no duplicates, no space-prefixed commands, append across shells
HISTCONTROL=ignoreboth
HISTSIZE=10000
HISTFILESIZE=20000
shopt -s histappend checkwinsize

eval "$(starship init bash)"


# Command shortcuts
alias update='sudo pacman -Syu'
alias install='sudo pacman -S'
alias remove='sudo pacman -Rns'
alias uninstall='sudo pacman -Rns'
alias list-package='pacman -Qe'

# Touchpad control (Hyprland)
unalias enabletouchpad disabletouchpad 2>/dev/null
enabletouchpad()  { hyprctl eval 'hl.device({ name = "synps/2-synaptics-touchpad", enabled = true })'; }
disabletouchpad() { hyprctl eval 'hl.device({ name = "synps/2-synaptics-touchpad", enabled = false })'; }

# Fastfetch shortcut
alias fetch='fastfetch --logo-type kitty-direct --logo ~/profile.png'

# YT-DLP shortcut
getmp3() {
    read -rp "Paste the link to download: " url
    yt-dlp -x --audio-format mp3 --audio-quality 0 \
        --embed-thumbnail --add-metadata \
        -o "$HOME/Music/%(title)s.%(ext)s" "$url"
}

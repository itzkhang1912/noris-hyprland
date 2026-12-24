#
# ~/.bashrc
#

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

alias fetch='fastfetch'


############################
# Vim
############################

alias vi="vim"

############################
# Quality of Life Aliases
############################

if command -v eza >/dev/null 2>&1; then
  alias ls="eza --icons always"
fi
alias ll="eza -lah"
alias la="eza -A"
alias l="eza -CF"

alias ..="cd .."
alias ...="cd ../.."

if command -v bat >/dev/null 2>&1; then
  alias cat="bat --paging=never"
fi

alias inv='nvim $(fzf -m --tmux --preview="bat --color=always {}")'

# Set up fzf key bindings and fuzzy completion
if command -v fzf >/dev/null 2>&1; then
  source <(fzf --zsh)
fi

n() {
    if (( $# == 0 )); then
        "${EDITOR:-vi}" "$HOME/Documents/notes/inbox.md"
        return
    fi

    echo "- $(date '+%Y-%m-%d %H:%M') | $*" >> "$HOME/Documents/notes/inbox.md"
}

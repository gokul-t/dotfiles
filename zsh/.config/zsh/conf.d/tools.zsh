if command -v fzf >/dev/null 2>&1; then
  source <(fzf --zsh)
fi

n() {
    if (( $# == 0 )); then
        sesh connect "Notes 📓"
        return
    fi

    echo "- $(date '+%Y-%m-%d %H:%M') | $*" >> "$HOME/Documents/notes/inbox.md"
}

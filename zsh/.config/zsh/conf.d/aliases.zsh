alias ai=$AI_AGENT
alias vi="vim"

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

# Shared fzf previewer for the pickers below. fzf runs this through a shell, so
# it stays POSIX and falls back when bat/eza/pdftotext are missing.
typeset -g _fzf_preview='
  f={}
  [ -e "$f" ] || exit 0
  if [ -d "$f" ]; then
    if command -v eza >/dev/null 2>&1; then
      eza --icons --tree --level=2 --color=always "$f"
    else
      ls -la "$f"
    fi
  else
    case $(file --mime-type -b "$f" 2>/dev/null) in
      text/*|application/json|application/xml|application/x-shellscript|inode/x-empty)
        if command -v bat >/dev/null 2>&1; then
          bat --color=always --style=numbers --line-range=:300 "$f"
        else
          sed -n "1,300p" "$f"
        fi ;;
      application/pdf)
        if command -v pdftotext >/dev/null 2>&1; then
          pdftotext -f 1 -l 3 "$f" -
        else
          file -b "$f"
        fi ;;
      *)
        file -b "$f" ;;
    esac
  fi
'

# Give fzf's built-in widgets the same preview, so Alt+C (cd) and Ctrl+T (file
# pick) behave like `o`/`editv`. These are env strings parsed by fzf, hence the
# single quotes around the preview command; the widget reads them at call time.
export FZF_ALT_C_OPTS="--preview='$_fzf_preview' --preview-window=right:60%"
export FZF_CTRL_T_OPTS="--preview='$_fzf_preview' --preview-window=right:60%"

# Same preview for the `**<TAB>` fuzzy completion popups. The previewer exits
# early for non-paths (ssh hosts, export names), so a stray pane stays blank
# instead of printing a `file:` error.
export FZF_COMPLETION_OPTS="--preview='$_fzf_preview' --preview-window=right:60%"
export FZF_COMPLETION_PATH_OPTS="--preview='$_fzf_preview' --preview-window=right:60%"

# Use fd instead of fzf's built-in walker for Ctrl+T / Alt+C / default listing:
# faster, and it honours .gitignore while still including dotfiles.
export FZF_CTRL_T_COMMAND='fd --type f --follow --hidden --exclude .git'
export FZF_ALT_C_COMMAND='fd --type d --follow --hidden --exclude .git'
export FZF_DEFAULT_COMMAND='fd --type f --follow --hidden --exclude .git'

# These used to be aliases. zsh refuses to define a function over a live alias,
# and aliases survive `source ~/.zshrc`, so drop any leftovers from an older
# config before defining the functions.
unalias openv o editv e 2>/dev/null
# `inv` was the previous name for `editv`; drop it so a re-source does not leave
# the old definition behind (unfunction, because it is a function, not an alias).
unfunction inv 2>/dev/null

# Pick one or more entries with a preview, then hand them to `open`.
# A function rather than an alias so zsh splits the picks into separate
# arguments instead of passing the whole newline-joined blob as one.
# With arguments it skips the picker, so `openv file` also reads naturally.
openv() {
  if (( $# )); then
    open "$@"
    return
  fi

  local -a picks
  picks=( ${(f)"$(
    fzf -m --walker=file,dir,follow,hidden \
        --preview="$_fzf_preview" \
        --preview-window=right:60%:wrap \
        --bind=ctrl-/:toggle-preview \
        --header='TAB: multi-select  ctrl-/: toggle preview'
  )"} )
  (( $#picks )) || { print -ru2 -- "openv: nothing selected"; return 130; }
  open "${picks[@]}"
}

# Short form: `o` to pick with a preview, `o file ...` to open directly.
o() { openv "$@" }

# The editing twin of `openv`: pick with a preview, or edit the given files.
editv() {
  if (( $# )); then
    nvim -- "$@"
    return
  fi

  local -a picks
  picks=( ${(f)"$(
    fzf -m --tmux --walker=file,dir,follow,hidden \
        --preview="$_fzf_preview" \
        --preview-window=right:60%:wrap \
        --bind=ctrl-/:toggle-preview \
        --header='TAB: multi-select  ctrl-/: toggle preview'
  )"} )
  (( $#picks )) || { print -ru2 -- "editv: nothing selected"; return 130; }
  nvim -- "${picks[@]}"
}

# Short form: `e` to pick with a preview, `e file ...` to edit directly.
e() { editv "$@" }

# Add every new function to the guard above as it is introduced, so a stale
# alias from an older config can never block the definition.
unalias rgf gbpick clip theyk 2>/dev/null

# Search file contents with ripgrep, pick a hit in fzf, jump to that line.
# fzf strips the ANSI from --color=always on output, so the parse is clean.
rgf() {
  local sel file line
  sel=$(rg --line-number --no-heading --color=always --smart-case -- "${*:-}" |
        fzf --ansi --delimiter=: \
            --preview='bat --color=always --style=numbers --highlight-line {2} -- {1}' \
            --preview-window='right:60%:+{2}/2') || return 130
  [[ -n $sel ]] || return 130
  file=${sel%%:*}
  line=${${sel#*:}%%:*}
  nvim "+$line" -- "$file"
}

# Switch git branch, most recently used first, with the branch log as preview.
# Named gbpick because oh-my-zsh already owns gsw/gco/gb/gst.
gbpick() {
  git rev-parse --git-dir >/dev/null 2>&1 ||
    { print -ru2 -- "gbpick: not a git repository"; return 1 }
  local branch
  branch=$(git branch --sort=-committerdate --format='%(refname:short)' |
           fzf --preview='git log --oneline --graph --decorate -20 -- {}' \
               --preview-window='right:60%' --header='switch branch') || return 130
  [[ -n $branch ]] || return 130
  git switch -- "$branch"
}

# One command for every archive format the machines are likely to see.
extract() {
  local archive
  for archive in "$@"; do
    [[ -f $archive ]] || { print -ru2 -- "extract: not a file: $archive"; continue }
    case $archive in
      *.tar.bz2|*.tbz2) tar xjf "$archive" ;;
      *.tar.gz|*.tgz)   tar xzf "$archive" ;;
      *.tar.xz|*.txz)   tar xJf "$archive" ;;
      *.tar)            tar xf  "$archive" ;;
      *.zip)
        if command -v unzip >/dev/null 2>&1; then
          unzip -q "$archive"
        else
          print -ru2 -- "extract: unzip not installed"
        fi ;;
      *.7z)
        if command -v 7z >/dev/null 2>&1; then
          7z x "$archive" >/dev/null
        else
          print -ru2 -- "extract: 7z not installed"
        fi ;;
      *.gz)  gunzip -k "$archive" ;;
      *.bz2) bunzip2 -k "$archive" ;;
      *) print -ru2 -- "extract: unknown archive: $archive" ;;
    esac
  done
}

# What is actually listening on this box (ss on Linux, lsof on macOS).
ports() {
  if command -v ss >/dev/null 2>&1; then
    ss -tulpn 2>/dev/null | column -t
  elif command -v lsof >/dev/null 2>&1; then
    lsof -nP -iTCP -sTCP:LISTEN
  else
    print -ru2 -- "ports: neither ss nor lsof is installed"
    return 1
  fi
}

# PATH one entry per line, instead of one unreadable colon-joined string.
path() { print -rl -- ${(s.:.)PATH} }

# Throwaway static server; prints the URL before blocking.
serve() {
  local port=${1:-8000}
  print -ru2 -- "Serving $PWD on http://localhost:$port"
  python3 -m http.server "$port"
}

# Clipboard helpers. `clip` copies, `pst` reads. Wayland first, then macOS
# pbcopy/pbpaste, then X11 xclip/xsel.
#
# Deliberately NOT named `paste`: that is the coreutils column-merge tool and
# shadowing it would break anything that calls it.
clip() {
  if command -v wl-copy >/dev/null 2>&1; then
    wl-copy "$@"
  elif command -v pbcopy >/dev/null 2>&1; then
    pbcopy "$@"
  elif command -v xclip >/dev/null 2>&1; then
    xclip -selection clipboard "$@"
  elif command -v xsel >/dev/null 2>&1; then
    xsel --clipboard --input "$@"
  else
    print -ru2 -- "clip: no clipboard tool (wl-copy/pbcopy/xclip/xsel)"
    return 1
  fi
}

theyk() {
  if command -v wl-paste >/dev/null 2>&1; then
    wl-paste "$@"
  elif command -v pbpaste >/dev/null 2>&1; then
    pbpaste "$@"
  elif command -v xclip >/dev/null 2>&1; then
    xclip -selection clipboard -output "$@"
  elif command -v xsel >/dev/null 2>&1; then
    xsel --clipboard --output "$@"
  else
    print -ru2 -- "theyk: no clipboard tool (wl-paste/pbpaste/xclip/xsel)"
    return 1
  fi
}

if command -v lazygit >/dev/null 2>&1; then
  alias lg="lazygit"
fi

if command -v fabric-ai >/dev/null 2>&1; then
  alias fabric="fabric-ai"
fi

# Reuse a single ssh-agent across login shells
if [[ -z "$SSH_AUTH_SOCK" ]]; then
  export SSH_AUTH_SOCK="$HOME/.ssh/agent.sock"
fi
ssh-add -l >/dev/null 2>&1
if [[ $? -eq 2 ]]; then
  mkdir -p "$HOME/.ssh"
  rm -f "$SSH_AUTH_SOCK"
  eval "$(ssh-agent -a "$SSH_AUTH_SOCK" -s)" >/dev/null
fi

if [[ -t 0 ]]; then
  export GPG_TTY="$(tty)"
fi

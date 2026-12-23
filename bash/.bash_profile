# .bash_profile

# Get the aliases and functions
if [ -f ~/.bashrc ]; then
  . ~/.bashrc
fi

# User specific environment and startup programs

if [[ $OSTYPE == "darwin"* ]]; then
  export PATH="$PATH:$HOME/Library/Application Support/JetBrains/Toolbox/scripts"
elif [[ $OSTYPE == "linux-gnu" ]]; then
  # Added by Toolbox App
  export PATH="$PATH:$HOME/.local/share/JetBrains/Toolbox/scripts"
fi

# Reuse a single ssh-agent across login shells.
if [[ -z "$SSH_AUTH_SOCK" ]]; then
  export SSH_AUTH_SOCK="$HOME/.ssh/agent.sock"
fi
if command -v ssh-add >/dev/null 2>&1; then
  ssh-add -l >/dev/null 2>&1
  if [[ $? -eq 2 ]]; then
    mkdir -p "$HOME/.ssh"
    rm -f "$SSH_AUTH_SOCK"
    eval "$(ssh-agent -a "$SSH_AUTH_SOCK" -s)" >/dev/null
  fi
fi

if [[ -t 0 ]]; then
  export GPG_TTY="$(tty)"
fi

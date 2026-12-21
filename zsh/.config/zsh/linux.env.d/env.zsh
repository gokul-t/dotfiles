[[ -d "$HOME/.local/share/JetBrains/Toolbox/scripts" ]] && export PATH="$PATH:$HOME/.local/share/JetBrains/Toolbox/scripts"

if [[ -x /home/linuxbrew/.linuxbrew/bin/brew ]]; then
  eval "$(/home/linuxbrew/.linuxbrew/bin/brew shellenv)"
fi

# Docker-API clients (oxker, docker CLI, testcontainers) default to
# /var/run/docker.sock, which Podman does not provide. Point them at the
# rootless Podman socket exposed by podman.socket, unless one is configured.
_podman_socket="${XDG_RUNTIME_DIR:-/run/user/$UID}/podman/podman.sock"
if [[ -z $DOCKER_HOST && -S $_podman_socket ]]; then
  export DOCKER_HOST="unix://$_podman_socket"
fi
unset _podman_socket

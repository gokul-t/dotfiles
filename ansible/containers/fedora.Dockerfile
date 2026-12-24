FROM fedora:44

ENV ANSIBLE_LOCAL_TEMP=/tmp/ansible-local

RUN dnf install -y \
      ansible-core \
      ca-certificates \
      curl \
      fontconfig \
      git \
      sudo \
      stow \
      unzip \
    && dnf clean all

RUN useradd -m -s /bin/bash dotuser \
    && echo "dotuser ALL=(ALL) NOPASSWD:ALL" > /etc/sudoers.d/dotuser \
    && chmod 0440 /etc/sudoers.d/dotuser

WORKDIR /workspace
COPY --chown=dotuser:dotuser . /workspace

RUN ANSIBLE_LOCAL_TEMP=/tmp/ansible-galaxy ansible-galaxy collection install -r ansible/requirements.yml -p /usr/share/ansible/collections

ENV DOTFILES_ANSIBLE_EXTRA_VARS='{"dotfiles_install_flatpak_apps":false,"dotfiles_install_linuxbrew_packages":false,"dotfiles_private_enabled":false,"dotfiles_fedora_skip_packages":["code","google-chrome-stable","gnome-shell-extension-apps-menu","gnome-shell-extension-background-logo","gnome-shell-extension-launch-new-instance","gnome-shell-extension-places-menu","gnome-shell-extension-window-list","gnome-tweaks","yazi","starship","ghostty","syncthing","vlc","fedy","tailscale"],"dotfiles_stow_target":"/tmp/dotfiles-test-home"}'

USER dotuser
ENV HOME=/home/dotuser DOTFILES_POST_CHECK=ansible/containers/verify-workstation.sh

CMD ["bash", "ansible/containers/test-provisioning.sh"]

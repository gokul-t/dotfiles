ARG BASE_IMAGE=ubuntu:24.04
FROM ${BASE_IMAGE}

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update \
    && apt-get install -y --no-install-recommends \
      ansible-core \
      ca-certificates \
      curl \
      git \
      fontconfig \
      python3-apt \
      sudo \
      stow \
      unzip

RUN useradd -m -s /bin/bash dotuser \
    && echo "dotuser ALL=(ALL) NOPASSWD:ALL" > /etc/sudoers.d/dotuser \
    && chmod 0440 /etc/sudoers.d/dotuser

WORKDIR /workspace
COPY --chown=dotuser:dotuser . /workspace

RUN ansible-galaxy collection install -r ansible/requirements.yml -p /usr/share/ansible/collections

ENV DOTFILES_ANSIBLE_EXTRA_VARS='{"dotfiles_install_snap_apps":false,"dotfiles_install_linuxbrew_packages":false,"dotfiles_private_enabled":false,"dotfiles_ubuntu_skip_packages":["adb","google-chrome-stable","gnome-shell-extension-manager","gnome-shell-extensions","gnome-tweaks","syncthing","vlc"],"dotfiles_stow_target":"/tmp/dotfiles-test-home"}'

USER dotuser
ENV HOME=/home/dotuser DOTFILES_POST_CHECK=ansible/containers/verify-workstation.sh

CMD ["bash", "ansible/containers/test-provisioning.sh"]

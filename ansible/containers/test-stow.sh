#!/usr/bin/env bash
# Exercises Stow package selection against disposable targets; never touches $HOME.
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$repo_root"

work="$(cd "$(mktemp -d)" && pwd -P)"
trap 'rm -rf "$work"' EXIT

fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }

run_stow() {
  local target="$1"; shift
  ansible-playbook -i ansible/inventory.ini ansible/site.yml --tags stow \
    -e "dotfiles_stow_target=$target" "$@"
}

# Default selection links only selected shared packages.
mkdir -p "$work/default"
default_args=(-e '{"dotfiles_stow_packages":["vim","tmux"]}')
run_stow "$work/default" "${default_args[@]}" | tee "$work/first.log"
grep -Eq 'changed=[1-9]' "$work/first.log" || fail "first run did not report changes"
[[ "$(readlink -f "$work/default/.vimrc")" == "$repo_root/vim/.vimrc" ]] || fail ".vimrc not linked"
[[ "$(readlink -f "$work/default/.tmux.conf")" == "$repo_root/tmux/.tmux.conf" ]] || fail ".tmux.conf not linked"
[[ ! -e "$work/default/.identity.conf" ]] || fail "private overlay identity linked by default"
[[ ! -e "$work/default/.bashrc" ]] || fail "unselected package was linked"
run_stow "$work/default" "${default_args[@]}" | tee "$work/second.log"
grep -Eq 'changed=0' "$work/second.log" || fail "second run reported changes"

# Explicit personal selection links the overlay when it is available.
if [[ -f "$repo_root/personal/ansible/packages/Brewfile" ]]; then
  mkdir -p "$work/personal"
  run_stow "$work/personal" \
    -e '{"dotfiles_stow_packages":["vim","tmux"],"dotfiles_private_enabled":true,"dotfiles_private_profile":"personal"}' \
    -e dotfiles_profile=personal >/dev/null
  [[ "$(readlink -f "$work/personal/.tmux.conf")" == "$repo_root/tmux/.tmux.conf" ]] || fail ".tmux.conf not linked"
  [[ "$(readlink -f "$work/personal/.config/mise/config.local.toml")" == "$repo_root/personal/.config/mise/config.local.toml" ]] || fail "personal mise overlay not linked"
  [[ ! -e "$work/personal/ansible" && ! -e "$work/personal/README.md" ]] || fail "personal provisioning files were linked"
fi

# Optional manifests must be discovered from files, not platform candidates.
mkdir -p "$work/manifest-overlay/ansible/packages"
ansible-playbook -i ansible/inventory.ini ansible/containers/test-private.yml \
  -e "dotfiles_private_path=$work/manifest-overlay" \
  -e '{"expected_manifests":[]}' >/dev/null
printf 'flathub org.example.Test\n' > "$work/manifest-overlay/ansible/packages/flatpak-packages.txt"
ansible-playbook -i ansible/inventory.ini ansible/containers/test-private.yml \
  -e "dotfiles_private_path=$work/manifest-overlay" \
  -e '{"expected_manifests":["flatpak-packages.txt"]}' >/dev/null
ansible-playbook -i ansible/inventory.ini ansible/containers/test-private.yml \
  -e "dotfiles_private_path=$work/manifest-overlay" \
  -e '{"dotfiles_install_flatpak_apps":false,"expected_manifests":[]}' >/dev/null

# Fedora selection combines overlays and respects optional packages and architecture.
ansible-playbook -i ansible/inventory.ini ansible/containers/test-fedora-packages.yml >/dev/null
ansible-playbook -i ansible/inventory.ini ansible/containers/test-fedora-packages.yml \
  -e '{"dotfiles_private_enabled":false,"dotfiles_install_flatpak_apps":false}' >/dev/null
ansible-playbook -i ansible/inventory.ini ansible/containers/test-fedora-packages.yml \
  -e dotfiles_test_arch=aarch64 >/dev/null

# Detect both complete and partially installed RPM Fusion release packages.
for missing in '[]' '["free"]' '["nonfree"]' '["free","nonfree"]'; do
  ansible-playbook -i ansible/inventory.ini ansible/containers/test-rpmfusion.yml \
    -e "{\"dotfiles_test_missing_rpms\":$missing}" >/dev/null
done

# VS Code installs only missing extensions and is idempotent.
printf 'example.existing\n' > "$work/vscode-extensions"
ansible-playbook -i ansible/inventory.ini ansible/containers/test-vscode.yml \
  -e "dotfiles_test_extension_state=$work/vscode-extensions" | tee "$work/vscode-first.log"
grep -Eq 'changed=[1-9]' "$work/vscode-first.log" || fail "VS Code extension was not installed"
ansible-playbook -i ansible/inventory.ini ansible/containers/test-vscode.yml \
  -e "dotfiles_test_extension_state=$work/vscode-extensions" | tee "$work/vscode-second.log"
grep -Eq 'changed=0' "$work/vscode-second.log" || fail "VS Code extensions were not idempotent"
mkdir -p "$work/vscode-no-manifest"
printf 'example.existing\n' > "$work/vscode-no-manifest-state"
ansible-playbook -i ansible/inventory.ini ansible/containers/test-vscode.yml \
  -e "dotfiles_private_path=$work/vscode-no-manifest" \
  -e "dotfiles_test_extension_state=$work/vscode-no-manifest-state" \
  -e '{"dotfiles_test_expected_extensions":["example.existing"]}' >/dev/null

# Resolve a generated JetBrains launcher only when the replacement is unique.
mkdir -p "$work/idea-one" "$work/idea-many" "$work/idea-present"
touch "$work/idea-one/jetbrains-idea-new.desktop" \
  "$work/idea-many/jetbrains-idea-new.desktop" "$work/idea-many/jetbrains-idea-other.desktop" \
  "$work/idea-present/jetbrains-idea-old.desktop" "$work/idea-present/jetbrains-idea-new.desktop"
ansible-playbook -i ansible/inventory.ini ansible/containers/test-gnome-favorites.yml \
  -e "dotfiles_gnome_desktop_entry_dir=$work/idea-one" \
  -e '{"dotfiles_test_expected_favorites":["example.desktop","jetbrains-idea-new.desktop"]}' >/dev/null
for entries in idea-many idea-present idea-absent; do
  ansible-playbook -i ansible/inventory.ini ansible/containers/test-gnome-favorites.yml \
    -e "dotfiles_gnome_desktop_entry_dir=$work/$entries" \
    -e '{"dotfiles_test_expected_favorites":["example.desktop","jetbrains-idea-old.desktop"]}' >/dev/null
done

# Installed-on-disk extensions may need a new Shell session to be visible.
mkdir -p "$work/extensions-user/user.ext" "$work/extensions-system/system.ext"
touch "$work/extensions-user/user.ext/metadata.json" "$work/extensions-system/system.ext/metadata.json"
ansible-playbook -i ansible/inventory.ini ansible/containers/test-gnome-extension-verification.yml \
  -e "dotfiles_gnome_user_extension_dir=$work/extensions-user" \
  -e "dotfiles_gnome_system_extension_dir=$work/extensions-system" \
  -e '{"dotfiles_gnome_extensions_enabled":["user.ext","system.ext","registered.ext"],"dotfiles_gnome_installed_extensions":{"stdout_lines":["registered.ext"]}}' >/dev/null
if ansible-playbook -i ansible/inventory.ini ansible/containers/test-gnome-extension-verification.yml \
  -e "dotfiles_gnome_user_extension_dir=$work/extensions-user" \
  -e "dotfiles_gnome_system_extension_dir=$work/extensions-system" \
  -e '{"dotfiles_gnome_extensions_enabled":["missing.ext"],"dotfiles_gnome_installed_extensions":{"stdout_lines":[]}}' >/dev/null 2>&1; then
  fail "a missing GNOME extension was accepted"
fi

# GNOME preference tests use a private D-Bus session and a disposable dconf database.
if command -v dbus-run-session >/dev/null && command -v dconf >/dev/null; then
  mkdir -p "$work/gnome-config"
  XDG_CONFIG_HOME="$work/gnome-config" DOTFILES_GNOME_TEST_WORK="$work" dbus-run-session -- bash -euo pipefail -c '
    ansible-playbook -i ansible/inventory.ini ansible/containers/test-gnome.yml | tee "$DOTFILES_GNOME_TEST_WORK/gnome-first.log"
    grep -Eq "changed=[1-9]" "$DOTFILES_GNOME_TEST_WORK/gnome-first.log"
    ansible-playbook -i ansible/inventory.ini ansible/containers/test-gnome.yml | tee "$DOTFILES_GNOME_TEST_WORK/gnome-second.log"
    grep -Eq "changed=0" "$DOTFILES_GNOME_TEST_WORK/gnome-second.log"
    ansible-playbook -i ansible/inventory.ini ansible/containers/test-gnome.yml \
      -e "dotfiles_private_path=$DOTFILES_GNOME_TEST_WORK/vscode-no-manifest" \
      -e dotfiles_test_missing_overlay=true >/dev/null
    if [[ -f personal/ansible/gnome-settings.yml ]]; then
      ansible-playbook -i ansible/inventory.ini ansible/containers/test-gnome.yml \
        -e "dotfiles_private_path=$PWD/personal" -e dotfiles_test_expected_from_overlay=true >/dev/null
    fi
    ansible-playbook -i ansible/inventory.ini ansible/containers/test-gnome-prefs.yml | tee "$DOTFILES_GNOME_TEST_WORK/gnome-prefs-first.log"
    grep -Eq "changed=[1-9]" "$DOTFILES_GNOME_TEST_WORK/gnome-prefs-first.log"
    ansible-playbook -i ansible/inventory.ini ansible/containers/test-gnome-prefs.yml | tee "$DOTFILES_GNOME_TEST_WORK/gnome-prefs-second.log"
    grep -Eq "changed=0" "$DOTFILES_GNOME_TEST_WORK/gnome-prefs-second.log"
    ansible-playbook -i ansible/inventory.ini ansible/containers/test-gnome-prefs.yml \
      -e dotfiles_private_enabled=false >/dev/null
    if [[ -f personal/ansible/gnome-extensions/blur-my-shell.dconf ]]; then
      ansible-playbook -i ansible/inventory.ini ansible/containers/test-gnome-personal-prefs.yml \
        | tee "$DOTFILES_GNOME_TEST_WORK/gnome-personal-prefs-first.log"
      grep -Eq "changed=[1-9]" "$DOTFILES_GNOME_TEST_WORK/gnome-personal-prefs-first.log"
      ansible-playbook -i ansible/inventory.ini ansible/containers/test-gnome-personal-prefs.yml \
        | tee "$DOTFILES_GNOME_TEST_WORK/gnome-personal-prefs-second.log"
      grep -Eq "changed=0" "$DOTFILES_GNOME_TEST_WORK/gnome-personal-prefs-second.log"
    fi
  '
else
  printf 'Skipping GNOME preference checks: dbus-run-session and dconf are required.\n'
fi

# Explicit override and exclusions.
mkdir -p "$work/override"
run_stow "$work/override" -e '{"dotfiles_stow_packages":["vim","tmux"],"dotfiles_stow_skip_packages":["tmux"],"dotfiles_private_enabled":false}' >/dev/null
[[ -L "$work/override/.vimrc" ]] || fail "override did not link vim"
[[ ! -e "$work/override/.tmux.conf" ]] || fail "exclusion not applied to explicit list"

# Unknown package fails; empty effective selection is a no-op.
mkdir -p "$work/unknown"
if run_stow "$work/unknown" -e '{"dotfiles_stow_packages":["nope"],"dotfiles_private_enabled":false}' >/dev/null 2>&1; then
  fail "unknown package did not fail"
fi
run_stow "$work/unknown" -e '{"dotfiles_stow_packages":["vim"],"dotfiles_stow_skip_packages":["vim"],"dotfiles_private_enabled":false}' >/dev/null
[[ ! -e "$work/unknown/.vimrc" ]] || fail "empty selection linked a package"

# Conflicts preserve files and fail only in strict mode.
mkdir -p "$work/conflict"
printf 'local\n' > "$work/conflict/.vimrc"
run_stow "$work/conflict" -e '{"dotfiles_stow_packages":["vim"],"dotfiles_private_enabled":false}' >/dev/null
[[ ! -L "$work/conflict/.vimrc" && "$(cat "$work/conflict/.vimrc")" == local ]] || fail "conflicting file overwritten"
if run_stow "$work/conflict" -e '{"dotfiles_stow_packages":["vim"],"dotfiles_private_enabled":false,"dotfiles_stow_strict":true}' >/dev/null 2>&1; then
  fail "strict mode did not fail"
fi

# Private work overlay with mise overlay (optional).
mkdir -p "$work/work-on" "$work/work-repo/work/.config/mise" \
  "$work/work-repo/work/ansible/packages" "$work/work-repo/vim"
touch "$work/work-repo/work/.config/mise/config.local.toml" \
  "$work/work-repo/work/ansible/packages/Brewfile" "$work/work-repo/work/README.md" \
  "$work/work-repo/vim/.vimrc"
printf 'ansible\nREADME.*\n' > "$work/work-repo/work/.stow-local-ignore"
run_stow "$work/work-on" \
  -e '{"dotfiles_stow_packages":["vim"],"dotfiles_private_enabled":true,"dotfiles_private_profile":"work"}' \
  -e "dotfiles_repo_path=$work/work-repo" \
  -e "dotfiles_private_path=$work/work-repo/work" \
  -e dotfiles_profile=work >/dev/null
[[ "$(readlink -f "$work/work-on/.config/mise/config.local.toml")" == "$work/work-repo/work/.config/mise/config.local.toml" ]] || fail "work mise overlay not linked"
[[ ! -e "$work/work-on/ansible" && ! -e "$work/work-on/README.md" ]] || fail "work provisioning files were linked"

# Work without mise overlay - mise file not present.
mkdir -p "$work/work-no-mise" "$work/work-no-mise-repo/work/ansible/packages" "$work/work-no-mise-repo/vim"
touch "$work/work-no-mise-repo/work/ansible/packages/Brewfile" \
  "$work/work-no-mise-repo/vim/.vimrc"
printf 'ansible\nREADME.*\n' > "$work/work-no-mise-repo/work/.stow-local-ignore"
run_stow "$work/work-no-mise" \
  -e '{"dotfiles_stow_packages":["vim"],"dotfiles_private_enabled":true,"dotfiles_private_profile":"work"}' \
  -e "dotfiles_repo_path=$work/work-no-mise-repo" \
  -e "dotfiles_private_path=$work/work-no-mise-repo/work" \
  -e dotfiles_profile=work >/dev/null
[[ ! -e "$work/work-no-mise/.config/mise/config.local.toml" ]] || fail "work mise should not be linked when absent"
[[ ! -e "$work/work-no-mise/ansible" && ! -e "$work/work-no-mise/README.md" ]] || fail "provisioning files should not be linked"

# Work missing submodule fails.
mkdir -p "$work/work-missing"
missing_path="${work}/absent"
if run_stow "$work/work-missing" \
  -e '{"dotfiles_stow_packages":["vim"],"dotfiles_private_enabled":true,"dotfiles_private_profile":"work"}' \
  -e "dotfiles_repo_path=$work/work-repo" \
  -e "dotfiles_private_path=$missing_path" \
  -e dotfiles_profile=work >"$work/missing.log" 2>&1; then
  fail "private overlay mode without the submodule did not fail"
fi
grep -q 'Private overlay directory' "$work/missing.log" || fail "missing overlay failed for the wrong reason"

if run_stow "$work/server-private" -e '{"dotfiles_stow_packages":["vim"],"dotfiles_private_enabled":true}' -e dotfiles_profile=server >/dev/null 2>&1; then
  fail "private overlay with the server profile did not fail"
fi

printf 'All Stow selection checks passed.\n'

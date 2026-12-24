#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
target=/tmp/dotfiles-test-home

[[ "$EUID" != 0 && -O "$target" && ! -L "$target/.config" && ! -L "$target/.config/nvim" ]]
[[ -z "$(find "$target" "$HOME" ! -user "$(id -un)" -print -quit)" ]]
for rel in .zshrc .zshenv .tmux.conf .config/nvim/init.lua bin/sesh-session; do
  [[ -L "$target/$rel" ]]
  resolved="$(readlink -f "$target/$rel")"
  case "$resolved" in
    "$repo_root"/*) ;;
    *) printf 'FAIL: %s does not resolve into the repository (%s).\n' "$rel" "$resolved"; exit 1 ;;
  esac
done
printf 'PASS: Representative workstation links resolve to the repository.\n'

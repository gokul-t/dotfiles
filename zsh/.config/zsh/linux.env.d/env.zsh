# Added by Toolbox App
[[ -d "$HOME/.local/share/JetBrains/Toolbox/scripts" ]] && export PATH="$PATH:$HOME/.local/share/JetBrains/Toolbox/scripts"

# Fedora installs these CLI tools through dnf; keep mise from shadowing them.
if [[ -r /etc/fedora-release ]]; then
  export MISE_DISABLE_TOOLS="${MISE_DISABLE_TOOLS:+$MISE_DISABLE_TOOLS,}uv,lazygit"
fi

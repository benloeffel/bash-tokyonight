#!/usr/bin/env bash
# Update bash-tokyonight: pull the latest version and refresh all managed files.
#
# What this updates:
#   - Pulls latest changes from git (fast-forward only; skips if repo is dirty)
#   - Starship Tokyo Night preset
#   - eza + bat theme files
#   - init.sh, fzf-tokyonight.sh, bat-tokyonight.sh (wiring + theme snippets)
#   - Rewires .bashrc block if the marker format changed
#
# What this preserves:
#   - shell.sh (your aliases, functions, shell options — edit this freely)
#   - Installed packages (fzf, zoxide, starship, bat, eza, atuin)
#   - JetBrainsMono Nerd Font
#   - atuin config and history database
#
# Usage:
#   ./update.sh               # refresh configs + themes
#   ./update.sh --update-ble  # also reinstall/update ble.sh

set -euo pipefail

UPDATE_BLE=0
for arg in "$@"; do
  case "$arg" in
    --update-ble) UPDATE_BLE=1 ;;
    -h|--help)
      sed -n '2,20p' "$0"
      exit 0 ;;
    *) printf '\033[1;31m[x]\033[0m Unknown flag: %s\n' "$arg" >&2; exit 1 ;;
  esac
done

log()  { printf '\033[1;34m[*]\033[0m %s\n' "$*"; }
ok()   { printf '\033[1;32m[+]\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m[!]\033[0m %s\n' "$*"; }

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
CONFIG_DIR="$HOME/.config/bash-tokyonight"

# Verify install exists before trying to update it
if [ ! -d "$CONFIG_DIR" ]; then
  warn "bash-tokyonight doesn't appear to be installed (no $CONFIG_DIR)."
  echo "Run install.sh first, then use update.sh to keep it current."
  exit 1
fi

# ---------- Pull latest from git ----------
log "Pulling latest from git..."
if git -C "$SCRIPT_DIR" pull --ff-only 2>/dev/null; then
  ok "Repository updated"
else
  warn "git pull skipped (no remote configured, dirty working tree, or non-fast-forward)"
  warn "Continuing with current local version"
fi

# ---------- Re-apply install (configs + themes only) ----------
ARGS=(--configs-only)
[ "$UPDATE_BLE" = "1" ] && ARGS+=(--update-ble)

log "Refreshing managed files..."
bash "$SCRIPT_DIR/install.sh" "${ARGS[@]}"

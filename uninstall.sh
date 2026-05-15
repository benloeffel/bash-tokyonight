#!/usr/bin/env bash
# Uninstall bash-tokyonight. Idempotent.
#
# Usage:
#   ./uninstall.sh                # remove configs + ble.sh, keep packages
#   ./uninstall.sh --purge        # also remove starship/eza/fzf/zoxide/bat/atuin packages
#   ./uninstall.sh --keep-font    # don't remove the Nerd Font

set -euo pipefail

PURGE=0
KEEP_FONT=0
for arg in "$@"; do
  case "$arg" in
    --purge) PURGE=1 ;;
    --keep-font) KEEP_FONT=1 ;;
    -h|--help)
      cat <<'HELP'
Uninstall bash-tokyonight. Idempotent.

Usage:
  ./uninstall.sh                # remove configs + ble.sh, keep packages
  ./uninstall.sh --purge        # also remove starship/eza/fzf/zoxide/bat/atuin packages
  ./uninstall.sh --keep-font    # don't remove the Nerd Font
HELP
      exit 0 ;;
    *) echo "Unknown flag: $arg"; exit 1 ;;
  esac
done

log()  { printf '\033[1;34m[*]\033[0m %s\n' "$*"; }
ok()   { printf '\033[1;32m[+]\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m[!]\033[0m %s\n' "$*"; }

MARKER_START="# >>> bash-tokyonight >>>"
MARKER_END="# <<< bash-tokyonight <<<"
BASHRC="$HOME/.bashrc"
CONFIG_DIR="$HOME/.config/bash-tokyonight"
STARSHIP_CONFIG="$HOME/.config/starship.toml"
EZA_CONFIG_DIR="$HOME/.config/eza"
FONT_DIR="$HOME/.local/share/fonts/JetBrainsMono"
BLE_DIR="$HOME/.local/share/blesh"

have() { command -v "$1" >/dev/null 2>&1; }

# ---------- Remove .bashrc block ----------
if [ -f "$BASHRC" ] && grep -qF "$MARKER_START" "$BASHRC"; then
  log "Removing block from .bashrc..."
  sed -i.tmp "/$MARKER_START/,/$MARKER_END/d" "$BASHRC" && rm -f "$BASHRC.tmp"
  ok "Cleaned .bashrc (backup at $BASHRC.bash-tokyonight.bak if you ever want the original)"
fi

# ---------- Remove managed config directory ----------
if [ -d "$CONFIG_DIR" ]; then
  log "Removing $CONFIG_DIR..."
  rm -rf "$CONFIG_DIR"
fi

# ---------- Starship config: remove only if we own it ----------
if [ -f "$STARSHIP_CONFIG" ] && grep -q "bash-tokyonight: managed file" "$STARSHIP_CONFIG"; then
  log "Removing managed starship.toml..."
  rm -f "$STARSHIP_CONFIG"
  # Restore latest backup if present
  LATEST_BAK="$(ls -1t "$STARSHIP_CONFIG".bak.* 2>/dev/null | head -n1 || true)"
  if [ -n "$LATEST_BAK" ]; then
    mv "$LATEST_BAK" "$STARSHIP_CONFIG"
    ok "Restored previous starship.toml from $LATEST_BAK"
  fi
else
  [ -f "$STARSHIP_CONFIG" ] && warn "Leaving starship.toml alone (not managed by us)"
fi

# ---------- eza theme ----------
# Remove only our theme file; leave the rest of ~/.config/eza/ intact.
EZA_THEME="$EZA_CONFIG_DIR/theme.yml"
if [ -f "$EZA_THEME" ]; then
  log "Removing eza Tokyo Night theme..."
  rm -f "$EZA_THEME"
  rmdir "$EZA_CONFIG_DIR" 2>/dev/null || true  # only succeeds if dir is now empty
fi

# ---------- bat Tokyo Night theme ----------
BAT_THEME_FILE="$HOME/.config/bat/themes/tokyonight_night.tmTheme"
if [ -f "$BAT_THEME_FILE" ]; then
  log "Removing bat Tokyo Night theme..."
  rm -f "$BAT_THEME_FILE"
  _bat=$(command -v bat 2>/dev/null || command -v batcat 2>/dev/null || true)
  [ -n "$_bat" ] && "$_bat" cache --build >/dev/null 2>&1 || true
fi

# ---------- ble.sh ----------
if [ -d "$BLE_DIR" ]; then
  log "Removing ble.sh..."
  rm -rf "$BLE_DIR" "$HOME/.local/share/doc/blesh" "$HOME/.blerc" 2>/dev/null || true
fi

# ---------- Font ----------
if [ "$KEEP_FONT" = "0" ] && [ -d "$FONT_DIR" ]; then
  log "Removing JetBrainsMono Nerd Font..."
  rm -rf "$FONT_DIR"
  fc-cache -f >/dev/null 2>&1 || true
fi

# ---------- Optional: purge packages ----------
if [ "$PURGE" = "1" ]; then
  OS="$(uname -s)"
  PKG=""
  SUDO=""
  if [ "$OS" = "Darwin" ]; then PKG="brew"
  else
    if have apt-get;   then PKG="apt"
    elif have dnf;     then PKG="dnf"
    elif have pacman;  then PKG="pacman"
    fi
    [ "$(id -u)" -ne 0 ] && SUDO="sudo"
  fi
  log "Purging packages (PKG=$PKG)..."
  PKGS=(starship zoxide fzf bat eza atuin)
  case "$PKG" in
    apt)    $SUDO apt-get remove -y "${PKGS[@]}" 2>/dev/null || true ;;
    dnf)    $SUDO dnf remove -y "${PKGS[@]}" 2>/dev/null || true ;;
    pacman) $SUDO pacman -Rns --noconfirm "${PKGS[@]}" 2>/dev/null || true ;;
    brew)   brew uninstall "${PKGS[@]}" 2>/dev/null || true ;;
  esac
  # atuin (curl-installed) lives in ~/.atuin
  rm -rf "$HOME/.atuin" "$HOME/.local/share/atuin" 2>/dev/null || true
  # starship/zoxide installed via curl scripts often go to /usr/local/bin
  for bin in starship zoxide; do
    if [ -f "/usr/local/bin/$bin" ]; then
      $SUDO rm -f "/usr/local/bin/$bin"
    fi
  done
fi

ok "Uninstall complete."
echo "Restart your terminal or run: exec bash"

#!/usr/bin/env bash
# bash-tokyonight: install a fish-like, Tokyo Night themed bash environment.
# Idempotent: safe to re-run. Uninstall via uninstall.sh.
#
# Usage:
#   ./install.sh                # full install
#   ./install.sh --no-font      # skip font install (use if you manage fonts elsewhere)
#   ./install.sh --no-atuin     # skip atuin (heavier, optional)
#
# Tested on: Debian/Ubuntu, Fedora, Arch. macOS support via Homebrew.

set -euo pipefail

# ---------- Config ----------
INSTALL_FONT=1
INSTALL_ATUIN=1
BLE_RELEASE_TAG="nightly"  # pin to a release tag (e.g. "v0.4.0") for reproducible installs
CONFIGS_ONLY=0   # 1 = skip packages/font/ble; set via --configs-only
UPDATE_BLE=0     # 1 = force-reinstall ble.sh; set via --update-ble
MARKER_START="# >>> bash-tokyonight >>>"
MARKER_END="# <<< bash-tokyonight <<<"
BASHRC="$HOME/.bashrc"
CONFIG_DIR="$HOME/.config/bash-tokyonight"
STARSHIP_CONFIG="$HOME/.config/starship.toml"
EZA_CONFIG_DIR="$HOME/.config/eza"
FONT_DIR="$HOME/.local/share/fonts"
BLE_DIR="$HOME/.local/share/blesh"

# ---------- Helpers ----------
log()  { printf '\033[1;34m[*]\033[0m %s\n' "$*"; }
ok()   { printf '\033[1;32m[+]\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m[!]\033[0m %s\n' "$*"; }
err()  { printf '\033[1;31m[x]\033[0m %s\n' "$*" >&2; }

have() { command -v "$1" >/dev/null 2>&1; }

# ---------- Args ----------
for arg in "$@"; do
  case "$arg" in
    --no-font)      INSTALL_FONT=0 ;;
    --no-atuin)     INSTALL_ATUIN=0 ;;
    --configs-only) CONFIGS_ONLY=1 ;;
    --update-ble)   UPDATE_BLE=1; CONFIGS_ONLY=1 ;;
    -h|--help)
      cat <<'HELP'
bash-tokyonight: install a fish-like, Tokyo Night themed bash environment.
Idempotent: safe to re-run. Update via update.sh. Uninstall via uninstall.sh.

Usage:
  ./install.sh                 # full install
  ./install.sh --no-font       # skip font install (use if you manage fonts elsewhere)
  ./install.sh --no-atuin      # skip atuin (heavier, optional)
  ./install.sh --configs-only  # refresh themes + configs only; skip packages/font/ble.sh
  ./install.sh --update-ble    # like --configs-only but also reinstalls ble.sh

Tested on: Debian/Ubuntu, Fedora, Arch. macOS support via Homebrew.
HELP
      exit 0 ;;
    *) err "Unknown flag: $arg"; exit 1 ;;
  esac
done

# ---------- Detect OS / package manager ----------
OS="$(uname -s)"
PKG=""
SUDO=""
if [ "$OS" = "Darwin" ]; then
  PKG="brew"
elif [ "$OS" = "Linux" ]; then
  if have apt-get;   then PKG="apt"
  elif have dnf;     then PKG="dnf"
  elif have pacman;  then PKG="pacman"
  else err "Unsupported Linux distro (need apt/dnf/pacman)"; exit 1
  fi
  [ "$(id -u)" -ne 0 ] && SUDO="sudo"
else
  err "Unsupported OS: $OS"; exit 1
fi
log "Detected: $OS / $PKG"

# ---------- Package install ----------
pkg_install() {
  case "$PKG" in
    apt)
      $SUDO apt-get update -qq
      $SUDO apt-get install -y --no-install-recommends "$@"
      ;;
    dnf)    $SUDO dnf install -y "$@" ;;
    pacman) $SUDO pacman -S --noconfirm --needed "$@" ;;
    brew)   brew install "$@" ;;
  esac
}

# Map generic name -> distro package name
pkg_for() {
  local name="$1"
  case "$PKG:$name" in
    apt:bat)        echo "bat" ;;        # binary may be called batcat on Debian/Ubuntu
    apt:fd)         echo "fd-find" ;;    # binary may be called fdfind
    *)              echo "$name" ;;
  esac
}

# ---------- Step 1: Base packages + CLI tools ----------
if [ "$CONFIGS_ONLY" = "0" ]; then
  log "Installing base packages..."
  BASE=(curl wget git unzip tar xz-utils make gawk fontconfig)
  case "$PKG" in
    apt)    pkg_install "${BASE[@]}" build-essential ;;
    dnf)    pkg_install curl wget git unzip tar xz make gawk fontconfig @"Development Tools" || pkg_install curl wget git unzip tar xz make gawk fontconfig ;;
    pacman) pkg_install curl wget git unzip tar xz make gawk fontconfig base-devel ;;
    brew)   : ;;  # macOS has these or they come with Xcode CLT
  esac

  log "Installing modern CLI tools..."
  TOOLS=(fzf zoxide starship bat eza)
  for t in "${TOOLS[@]}"; do
    pkg_install "$(pkg_for "$t")" || warn "Failed to install $t via $PKG, will try fallback later"
  done

  # Atuin (optional)
  if [ "$INSTALL_ATUIN" = "1" ]; then
    if ! have atuin; then
      log "Installing atuin..."
      curl --proto '=https' --tlsv1.2 -LsSf https://setup.atuin.sh | sh || warn "atuin install failed"
    fi
  fi

  # Fallback installs via official scripts if package manager couldn't install them.
  # These scripts are fetched over TLS from their authoritative upstream sources.
  if ! have starship; then
    log "Installing starship via official script..."
    curl --proto '=https' --tlsv1.2 -fsSL https://starship.rs/install.sh | sh -s -- --yes
  fi
  if ! have zoxide; then
    log "Installing zoxide via official script..."
    curl --proto '=https' --tlsv1.2 -fsSL https://raw.githubusercontent.com/ajeetdsouza/zoxide/main/install.sh | sh
  fi
fi

# ---------- Step 2: Nerd Font (JetBrainsMono) ----------
if [ "$INSTALL_FONT" = "1" ] && [ "$CONFIGS_ONLY" = "0" ]; then
  if fc-list 2>/dev/null | grep -qi "JetBrainsMono Nerd Font"; then
    ok "JetBrainsMono Nerd Font already installed"
  else
    log "Installing JetBrainsMono Nerd Font..."
    mkdir -p "$FONT_DIR"
    TMPZIP="$(mktemp -d)/JetBrainsMono.zip"
    curl --proto '=https' --tlsv1.2 -fLo "$TMPZIP" \
      https://github.com/ryanoasis/nerd-fonts/releases/latest/download/JetBrainsMono.zip
    unzip -oq "$TMPZIP" -d "$FONT_DIR/JetBrainsMono"
    rm -f "$TMPZIP"
    fc-cache -f "$FONT_DIR" >/dev/null 2>&1 || true
    ok "Font installed. Set your terminal font to 'JetBrainsMono Nerd Font'."
  fi
fi

# ---------- Step 3: ble.sh ----------
if [ "$CONFIGS_ONLY" = "1" ] && [ "$UPDATE_BLE" = "0" ]; then
  :  # skip in configs-only mode unless --update-ble was passed
elif [ -f "$BLE_DIR/ble.sh" ] && [ "$UPDATE_BLE" = "0" ]; then
  ok "ble.sh already installed"
else
  log "Installing ble.sh ($BLE_RELEASE_TAG)..."
  BLE_TMP="$(mktemp -d)"
  BLE_URL="https://github.com/akinomyoga/ble.sh/releases/download/$BLE_RELEASE_TAG/ble-$BLE_RELEASE_TAG.tar.xz"
  curl --proto '=https' --tlsv1.2 -fL "$BLE_URL" | tar xJf - -C "$BLE_TMP"
  bash "$BLE_TMP/ble-$BLE_RELEASE_TAG/ble.sh" --install "$HOME/.local/share"
  rm -rf "$BLE_TMP"
  ok "ble.sh installed to $BLE_DIR"
fi

# ---------- Step 4: Starship Tokyo Night preset ----------
log "Writing starship Tokyo Night preset..."
mkdir -p "$(dirname "$STARSHIP_CONFIG")"
if [ -f "$STARSHIP_CONFIG" ] && ! grep -q "bash-tokyonight" "$STARSHIP_CONFIG" 2>/dev/null; then
  # Only back up if no previous backup exists
  if ! ls "$STARSHIP_CONFIG".bak.* >/dev/null 2>&1; then
    cp "$STARSHIP_CONFIG" "$STARSHIP_CONFIG.bak.$(date +%s)"
    warn "Backed up existing starship.toml"
  fi
fi
starship preset tokyo-night -o "$STARSHIP_CONFIG"
# Tag it so uninstall can identify ownership
printf '\n# bash-tokyonight: managed file (safe to edit; tag preserves uninstall detection)\n' >> "$STARSHIP_CONFIG"

# ---------- Step 5: eza Tokyo Night theme ----------
log "Installing eza Tokyo Night theme..."
mkdir -p "$EZA_CONFIG_DIR"
curl --proto '=https' --tlsv1.2 -fLo "$EZA_CONFIG_DIR/theme.yml" \
  https://raw.githubusercontent.com/eza-community/eza-themes/main/themes/tokyonight.yml

# ---------- Step 6: bat Tokyo Night theme ----------
BAT_CMD=""
if have bat;      then BAT_CMD="bat"
elif have batcat; then BAT_CMD="batcat"
fi
if [ -n "$BAT_CMD" ]; then
  BAT_THEME_DIR="$HOME/.config/bat/themes"
  mkdir -p "$BAT_THEME_DIR"
  if [ ! -f "$BAT_THEME_DIR/tokyonight_night.tmTheme" ]; then
    log "Installing bat Tokyo Night theme..."
    curl --proto '=https' --tlsv1.2 -fLo "$BAT_THEME_DIR/tokyonight_night.tmTheme" \
      "https://raw.githubusercontent.com/folke/tokyonight.nvim/main/extras/bat/tokyonight_night.tmTheme" \
      && "$BAT_CMD" cache --build >/dev/null 2>&1 \
      && ok "bat Tokyo Night theme installed" \
      || warn "bat theme download failed; using built-in fallback"
  else
    ok "bat Tokyo Night theme already installed"
  fi
fi

# ---------- Step 7: Config directory with managed snippets ----------
log "Writing managed config snippets..."
mkdir -p "$CONFIG_DIR"

# Tokyo Night fzf colors (from folke/tokyonight.nvim extras)
cat > "$CONFIG_DIR/fzf-tokyonight.sh" <<'EOF'
# Tokyo Night colors for fzf
export FZF_DEFAULT_OPTS="$FZF_DEFAULT_OPTS \
--color=fg:#c0caf5,bg:#1a1b26,hl:#7aa2f7 \
--color=fg+:#c0caf5,bg+:#292e42,hl+:#7aa2f7 \
--color=info:#7dcfff,prompt:#7dcfff,pointer:#7dcfff \
--color=marker:#9ece6a,spinner:#9ece6a,header:#9ece6a"
EOF

# Bat theme
cat > "$CONFIG_DIR/bat-tokyonight.sh" <<'EOF'
# Use the real Tokyo Night theme if installed; fall back to the closest built-in.
_bat=$(command -v bat 2>/dev/null || command -v batcat 2>/dev/null || true)
if [ -n "$_bat" ] && "$_bat" --list-themes 2>/dev/null | grep -q "tokyonight_night"; then
  export BAT_THEME="tokyonight_night"
else
  export BAT_THEME="${BAT_THEME:-Coldark-Dark}"
fi
unset _bat
EOF

# Main aliases / functions / shell options
# Preserved on --configs-only so user edits survive updates.
if [ "$CONFIGS_ONLY" = "0" ] || [ ! -f "$CONFIG_DIR/shell.sh" ]; then
cat > "$CONFIG_DIR/shell.sh" <<'EOF'
# History
shopt -s histappend
HISTSIZE=100000
HISTFILESIZE=100000
HISTCONTROL=ignoreboth:erasedups
PROMPT_COMMAND='history -a'

# Globbing & cd quality of life
shopt -s globstar 2>/dev/null
shopt -s nocaseglob
shopt -s autocd 2>/dev/null
shopt -s cdspell 2>/dev/null
shopt -s checkwinsize

# Colors
export CLICOLOR=1
alias grep='grep --color=auto'
alias diff='diff --color=auto'
alias ip='ip --color=auto'

# Aliases
alias ..='cd ..'
alias ...='cd ../..'
alias ....='cd ../../..'

# eza replaces ls
if command -v eza >/dev/null 2>&1; then
  alias ls='eza --group-directories-first --icons=auto'
  alias ll='eza -lah --group-directories-first --icons=auto --git'
  alias la='eza -a --group-directories-first --icons=auto'
  alias lt='eza --tree --level=2 --icons=auto'
else
  alias ll='ls -lah'
  alias la='ls -A'
fi

# bat replaces cat (binary is batcat on Debian/Ubuntu)
if command -v batcat >/dev/null 2>&1 && ! command -v bat >/dev/null 2>&1; then
  alias bat='batcat'
fi

# Useful functions
mkcd() { mkdir -p "$1" && cd "$1"; }
extract() {
  [ -f "$1" ] || { echo "Not a file: $1"; return 1; }
  case "$1" in
    *.tar.bz2|*.tbz2) tar xjf "$1" ;;
    *.tar.gz|*.tgz)   tar xzf "$1" ;;
    *.tar.xz)         tar xJf "$1" ;;
    *.tar)            tar xf  "$1" ;;
    *.bz2)            bunzip2 "$1" ;;
    *.gz)             gunzip  "$1" ;;
    *.zip)            unzip   "$1" ;;
    *.7z)             7z x    "$1" ;;
    *.rar)            unrar x "$1" ;;
    *) echo "Don't know how to extract: $1"; return 1 ;;
  esac
}
EOF
else
  ok "Preserving existing shell.sh (user-editable — edit it to add your own aliases)"
fi

# Init wrapper that pulls everything together
cat > "$CONFIG_DIR/init.sh" <<'EOF'
# bash-tokyonight init — sourced from .bashrc

# Only run for interactive shells
case $- in *i*) ;; *) return ;; esac

CONFIG_DIR="$HOME/.config/bash-tokyonight"

# Shell options, aliases, functions
[ -f "$CONFIG_DIR/shell.sh" ] && . "$CONFIG_DIR/shell.sh"

# bash-completion
if [ -f /etc/bash_completion ]; then . /etc/bash_completion
elif [ -f /usr/share/bash-completion/bash_completion ]; then . /usr/share/bash-completion/bash_completion
fi

# Attach ble.sh (must come before fzf/atuin keybindings per ble.sh docs)
[ -f "$HOME/.local/share/blesh/ble.sh" ] && source -- "$HOME/.local/share/blesh/ble.sh" --noattach

# fzf keybindings & completion (paths vary by distro)
for f in \
  /usr/share/doc/fzf/examples/key-bindings.bash \
  /usr/share/fzf/key-bindings.bash \
  /opt/homebrew/opt/fzf/shell/key-bindings.bash \
  "$HOME/.fzf/shell/key-bindings.bash"; do
  [ -f "$f" ] && . "$f" && break
done
for f in \
  /usr/share/doc/fzf/examples/completion.bash \
  /usr/share/fzf/completion.bash \
  /opt/homebrew/opt/fzf/shell/completion.bash \
  "$HOME/.fzf/shell/completion.bash"; do
  [ -f "$f" ] && . "$f" && break
done
[ -f "$CONFIG_DIR/fzf-tokyonight.sh" ] && . "$CONFIG_DIR/fzf-tokyonight.sh"

# bat theme
[ -f "$CONFIG_DIR/bat-tokyonight.sh" ] && . "$CONFIG_DIR/bat-tokyonight.sh"

# zoxide
command -v zoxide >/dev/null 2>&1 && eval "$(zoxide init bash)"

# atuin (replaces Ctrl-R history)
command -v atuin >/dev/null 2>&1 && eval "$(atuin init bash --disable-up-arrow)"

# starship prompt — must be last so it wraps anything that sets PS1
command -v starship >/dev/null 2>&1 && eval "$(starship init bash)"

# Now attach ble.sh (after PROMPT_COMMAND modifications)
[ "${BLE_VERSION-}" ] && ble-attach
EOF

# Atuin privacy: write a default config that disables cloud sync on first run.
# The user can opt in by running `atuin login` and setting auto_sync = true.
if have atuin; then
  ATUIN_CONF_DIR="$HOME/.config/atuin"
  mkdir -p "$ATUIN_CONF_DIR"
  if [ ! -f "$ATUIN_CONF_DIR/config.toml" ]; then
    cat > "$ATUIN_CONF_DIR/config.toml" <<'EOF'
# bash-tokyonight default: cloud sync is disabled for privacy.
# To sync history across machines: run `atuin login`, then set auto_sync = true.
auto_sync = false
sync_frequency = "0"
EOF
    ok "Wrote atuin config (cloud sync disabled by default)"
  fi
fi

# ---------- Step 8: Wire into .bashrc ----------
log "Wiring into .bashrc..."
touch "$BASHRC"
# Back up bashrc once
if [ ! -f "$BASHRC.bash-tokyonight.bak" ]; then
  cp "$BASHRC" "$BASHRC.bash-tokyonight.bak"
  ok "Backed up $BASHRC to $BASHRC.bash-tokyonight.bak"
fi

# Remove any previous managed block (idempotency)
if grep -qF "$MARKER_START" "$BASHRC"; then
  sed -i.tmp "/$MARKER_START/,/$MARKER_END/d" "$BASHRC" && rm -f "$BASHRC.tmp"
fi

# Append fresh block
cat >> "$BASHRC" <<EOF
$MARKER_START
# Managed by bash-tokyonight. Edit ~/.config/bash-tokyonight/ files instead.
[ -f "\$HOME/.config/bash-tokyonight/init.sh" ] && . "\$HOME/.config/bash-tokyonight/init.sh"
$MARKER_END
EOF

ok "Install complete."
cat <<MSG

Next steps:
  1. Set your terminal emulator's font to: JetBrainsMono Nerd Font
  2. Apply the Tokyo Night color scheme to your terminal emulator
     (per-terminal instructions in INSTALL.md).
  3. Restart your terminal or run: exec bash

If your default shell is fish, switch with:
  chsh -s "\$(command -v bash)"

To update themes + configs in the future: ./update.sh
To remove everything:                     ./uninstall.sh
MSG

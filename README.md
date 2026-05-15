# bash-tokyonight

Fish-like bash environment with Tokyo Night theming. Personal setup, idempotent install.

## Install

```bash
git clone https://github.com/benloeffel/bash-tokyonight ~/tools/bash-tokyonight
~/tools/bash-tokyonight/install.sh
```

Then set terminal font to **JetBrainsMono Nerd Font** and apply the Tokyo Night color scheme to the terminal emulator (see [INSTALL.md](INSTALL.md)).

Flags: `--no-font`, `--no-atuin`.

## Uninstall

```bash
~/bash-tokyonight/uninstall.sh           # remove configs
~/bash-tokyonight/uninstall.sh --purge   # also remove CLI tools
```

## Stack

ble.sh · fzf · zoxide · starship · eza · bat · atuin · JetBrainsMono Nerd Font

## Layout

```
~/.bashrc                            # sourcing line in markers
~/.config/bash-tokyonight/           # managed configs (edit these)
~/.config/starship.toml              # Tokyo Night preset
~/.config/eza/theme.yml              # Tokyo Night theme
~/.local/share/blesh/                # ble.sh
```

Full guide: [INSTALL.md](INSTALL.md).

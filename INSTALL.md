# bash-tokyonight — Full Installation Guide

The installer handles fonts, shell tools, and prompt theming automatically. The one thing it cannot do is set your **terminal emulator's color palette** — that requires a one-time manual step per terminal.

---

## 1. Terminal Color Scheme

Pick your terminal below and apply the Tokyo Night palette.

### Windows Terminal (WSL — recommended)

Open **Settings → Open JSON file** (`Ctrl+Shift+,`) and add the following object to the `"schemes"` array:

```json
{
  "name": "Tokyo Night",
  "background": "#1a1b26",
  "foreground": "#c0caf5",
  "selectionBackground": "#283457",
  "cursorColor": "#c0caf5",
  "black":         "#15161e",
  "red":           "#f7768e",
  "green":         "#9ece6a",
  "yellow":        "#e0af68",
  "blue":          "#7aa2f7",
  "purple":        "#bb9af7",
  "cyan":          "#7dcfff",
  "white":         "#a9b1d6",
  "brightBlack":   "#414868",
  "brightRed":     "#f7768e",
  "brightGreen":   "#9ece6a",
  "brightYellow":  "#e0af68",
  "brightBlue":    "#7aa2f7",
  "brightPurple":  "#bb9af7",
  "brightCyan":    "#7dcfff",
  "brightWhite":   "#c0caf5"
}
```

Then find your WSL profile in `"profiles"` → `"list"` and set:

```json
"colorScheme": "Tokyo Night"
```

### Alacritty

Add to `~/.config/alacritty/alacritty.toml`:

```toml
[colors.primary]
background = "#1a1b26"
foreground = "#c0caf5"

[colors.cursor]
text   = "#1a1b26"
cursor = "#c0caf5"

[colors.selection]
background = "#283457"

[colors.normal]
black   = "#15161e"
red     = "#f7768e"
green   = "#9ece6a"
yellow  = "#e0af68"
blue    = "#7aa2f7"
magenta = "#bb9af7"
cyan    = "#7dcfff"
white   = "#a9b1d6"

[colors.bright]
black   = "#414868"
red     = "#f7768e"
green   = "#9ece6a"
yellow  = "#e0af68"
blue    = "#7aa2f7"
magenta = "#bb9af7"
cyan    = "#7dcfff"
white   = "#c0caf5"
```

### Kitty

Add to `~/.config/kitty/kitty.conf`:

```
background            #1a1b26
foreground            #c0caf5
selection_background  #283457
cursor                #c0caf5
color0   #15161e
color1   #f7768e
color2   #9ece6a
color3   #e0af68
color4   #7aa2f7
color5   #bb9af7
color6   #7dcfff
color7   #a9b1d6
color8   #414868
color9   #f7768e
color10  #9ece6a
color11  #e0af68
color12  #7aa2f7
color13  #bb9af7
color14  #7dcfff
color15  #c0caf5
```

### GNOME Terminal

Use [Gogh](https://github.com/Gogh-Co/Gogh) to apply the theme in one command:

```bash
bash -c "$(curl -fsSL https://git.io/vQgMr)"
```

Select **Tokyo Night** from the interactive menu.

### iTerm2 (macOS)

Download the preset from the tokyonight.nvim extras:

```bash
curl -fLo ~/Downloads/tokyonight_night.itermcolors \
  https://raw.githubusercontent.com/folke/tokyonight.nvim/main/extras/iterm/tokyonight_night.itermcolors
```

Then in iTerm2: **Preferences → Profiles → Colors → Color Presets → Import** — select the downloaded file, then activate it.

---

## 2. Font

The installer places **JetBrainsMono Nerd Font** in `~/.local/share/fonts/`. Configure your terminal to use it:

- **Font name**: `JetBrainsMono Nerd Font`
- **Style**: Regular (or Medium)
- **Size**: 11–13 pt

If icons still show as squares after setting the font, restart the terminal completely (not just a new tab).

---

## 3. bat Theme

The installer automatically downloads the real Tokyo Night `.tmTheme` for `bat` and rebuilds the cache. If you installed `bat` after running the script, rebuild manually:

```bash
mkdir -p ~/.config/bat/themes
curl -fLo ~/.config/bat/themes/tokyonight_night.tmTheme \
  https://raw.githubusercontent.com/folke/tokyonight.nvim/main/extras/bat/tokyonight_night.tmTheme
bat cache --build        # or: batcat cache --build
```

---

## 4. Troubleshooting

**Prompt icons are squares or `?` characters**
Your terminal font is not set to JetBrainsMono Nerd Font. See §2.

**`starship` shows a plain `$` prompt**
Ensure `exec bash` was run after install. Confirm with `echo $STARSHIP_SESSION_KEY` — it should be non-empty.

**ble.sh completions aren't working**
Run `echo $BLE_VERSION`. If empty, ble.sh didn't attach. Check that `~/.local/share/blesh/ble.sh` exists; if not, re-run `install.sh`.

**`atuin` not recording history**
Run `atuin login` to sync across machines, or just use it locally — history is recorded to `~/.local/share/atuin/` regardless.

**`z` / `zoxide` not jumping**
zoxide learns from your `cd` usage. After visiting a few directories it will start offering completions. Use `zi` for interactive selection via fzf.

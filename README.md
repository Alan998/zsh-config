# zsh-config

Modular Zsh configuration using XDG directories, [antidote](https://antidote.sh/) for plugin management, custom pure-zsh vi mode, and `fzf` / `fzf-tab` completion.

## Requirements

- **Zsh**
- **antidote** — installed at `/usr/share/zsh-antidote/antidote.zsh` (Arch/AUR: `yay -S zsh-antidote`)
- **fzf** — for history/file/directory widgets and `fzf-tab` completion

### Optional tools

- `fd` — faster file/directory walker for `fzf` (respects `.gitignore`)
- `bat` — syntax-highlighted file previews for `Ctrl+T`
- `eza` — directory previews with icons for `cd` completion (falls back to `ls`)
- `nvim` — default `$EDITOR` set in `.zshenv`

## Installation

1. Clone this repository into `~/.config/zsh`:

   ```bash
   git clone https://github.com/Alan998/zsh-config.git ~/.config/zsh
   ```

2. Symlink `.zshenv` into your home directory so Zsh sets `ZDOTDIR="$HOME/.config/zsh"`:

   ```bash
   ln -sf ~/.config/zsh/.zshenv ~/.zshenv
   ```

   > If you prefer not to symlink, copy `~/.config/zsh/.zshenv` to `~/.zshenv` instead.

3. Start a new Zsh session:

   ```bash
   exec zsh
   ```

   On first launch, `antidote` will clone the plugins listed in `.zsh_plugins.txt` and generate `.zsh_plugins.zsh` automatically.

4. *(Optional)* Create `~/.config/zsh/local.zsh` for machine-local overrides (ignored by git).

## Structure

| Path | Description |
| --- | --- |
| `.zshenv` | Sets `ZDOTDIR`, `EDITOR`, and adds `~/.local/bin` to `PATH` (symlink to `~/.zshenv`) |
| `.zshrc` | Main entry point; loads `conf.d/`, manages static `antidote` bundle, and sources `local.zsh` |
| `.zsh_plugins.txt` | Antidote plugin list (`zsh-completions`, `compinit`, `fzf-tab`, `zsh-autosuggestions`, `fast-syntax-highlighting`) |
| `plugins/compinit/` | Cached `compinit` loader (`zcompdump` rebuilt at most every 24h and compiled in the background) |
| `conf.d/options.zsh` | Shell options and pure-zsh git branch/state prompt |
| `conf.d/history.zsh` | History stored under `$XDG_STATE_HOME/zsh/history` |
| `conf.d/vi-mode.zsh` | Custom vi mode with cursor/mode indicator, text objects, surround (`ds`/`cs`/`ys`/`S`), and `vv` to edit in `$EDITOR` |
| `conf.d/fzf.zsh` | `FZF_DEFAULT_OPTS` (`Alt+j`/`Alt+k`, `Ctrl+d`/`Ctrl+u`) and `Ctrl+R`/`Ctrl+T`/`Alt+C` bindings |
| `conf.d/completion.zsh` | Completion styling, `fzf-tab` previews/group switching (`<`/`>`), and `zsh-autosuggestions` |
| `conf.d/aliases.zsh` | Basic shell aliases |

## Updating Plugins

```zsh
antidote update
```

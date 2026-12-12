# fzf look & behaviour + key bindings. Loaded BEFORE plugins (after vi-mode.zsh)
# so autosuggestions / syntax highlighting wrap the fzf widgets.
export FZF_DEFAULT_OPTS="--height=40% --layout=reverse --border --info=inline \
	--bind=alt-j:down,alt-k:up,ctrl-d:half-page-down,ctrl-u:half-page-up"

# Use fd (respects .gitignore) when available
if (( $+commands[fd] )); then
	export FZF_DEFAULT_COMMAND='fd --type f --hidden --follow --exclude .git'
	export FZF_CTRL_T_COMMAND="$FZF_DEFAULT_COMMAND"
	export FZF_ALT_C_COMMAND='fd --type d --hidden --follow --exclude .git'
fi

# Ctrl-R: '?' toggles a preview of the full (wrapped) command
export FZF_CTRL_R_OPTS="--preview 'echo {}' --preview-window=down:3:hidden:wrap --bind '?:toggle-preview'"

# Built-in walker (used when fd isn't installed): skip toolchains, caches, flatpak data
_fzf_skip=".git,node_modules,.cache,.rustup,.cargo,.var,__pycache__"
# Ctrl-T: preview files with bat if installed.
# Built from scratch, never appended: these vars are exported, so appending
# added another copy in every nested shell (nvim :terminal, `zsh`, ...).
FZF_CTRL_T_OPTS="--walker-skip=$_fzf_skip"
if (( $+commands[bat] )); then
	FZF_CTRL_T_OPTS+=" --preview 'bat --color=always --style=numbers --line-range=:300 {}'"
fi
export FZF_CTRL_T_OPTS
export FZF_ALT_C_OPTS="--walker-skip=$_fzf_skip"
unset _fzf_skip

# Key bindings: Ctrl-R history, Ctrl-T files, Alt-C cd (emacs, viins, vicmd).
# Prefer the packaged file (no fork); fall back to `fzf --zsh`.
if [[ -r /usr/share/fzf/key-bindings.zsh ]]; then
	source /usr/share/fzf/key-bindings.zsh
elif (( $+commands[fzf] )); then
	source <(fzf --zsh)
fi

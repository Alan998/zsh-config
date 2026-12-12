# Completion styling, fzf-tab and autosuggestions configuration
zstyle ':completion:*' use-cache on
zstyle ':completion:*' cache-path "${XDG_CACHE_HOME:-$HOME/.cache}/zsh/zcompcache"
zstyle ':completion:*' matcher-list 'm:{a-z}={A-Za-z}' 'r:|[._-]=* r:|=*' 'l:|=* r:|=*'
# LS_COLORS isn't set by anything else, which left list-colors empty (no colors).
# It's exported, so only the first shell pays for the dircolors fork.
if [[ -z $LS_COLORS ]] && (( $+commands[dircolors] )); then
	eval "$(dircolors -b)"
fi
zstyle ':completion:*' list-colors ${(s.:.)LS_COLORS}
zstyle ':completion:*:descriptions' format '[%d]'   # fzf-tab uses this for groups
zstyle ':completion:*:git-checkout:*' sort false
zstyle ':completion:*' menu no                       # let fzf-tab take over

# fzf-tab
zstyle ':fzf-tab:*' switch-group '<' '>'             # cycle completion groups
zstyle ':fzf-tab:*' use-fzf-default-opts yes
# fzf-tab sizes fzf to exactly fit the candidates and doesn't count the 2 rows
# --border (from FZF_DEFAULT_OPTS) adds, so the last candidates got hidden.
zstyle ':fzf-tab:*' fzf-flags --no-border

# Directory previews (uses eza if installed, else ls)
if (( $+commands[eza] )); then
	zstyle ':fzf-tab:complete:cd:*' fzf-preview 'eza -1 --color=always --icons $realpath'
else
	zstyle ':fzf-tab:complete:cd:*' fzf-preview 'ls -1 --color=always $realpath'
fi
zstyle ':fzf-tab:complete:systemctl-*:*' fzf-preview 'SYSTEMD_COLORS=1 systemctl status $word'

# Autosuggestions
ZSH_AUTOSUGGEST_STRATEGY=(history completion)
ZSH_AUTOSUGGEST_BUFFER_MAX_SIZE=20
ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE='fg=8'
# Bind widgets once instead of re-wrapping ~240 widgets on every prompt
# (that cost ~60 ms of lag after each command). Must be set before the first
# prompt; widgets created later won't get autosuggest wrappers.
ZSH_AUTOSUGGEST_MANUAL_REBIND=1

# $ZDOTDIR/.zshrc

# ---- settings that must exist BEFORE plugins load -----------------------
for f in "$ZDOTDIR"/conf.d/{options,history,vi-mode,fzf}.zsh; do
	[[ -r $f ]] && source "$f"
done

# ---- antidote ------------------------------------------------------------
# Arch (AUR: zsh-antidote)
# Only load antidote itself when .zsh_plugins.txt is newer than the generated
# static file; otherwise just source the static file (skips ~30 ms).
zstyle ':antidote:bundle' use-friendly-names 'yes'
zsh_plugins="$ZDOTDIR/.zsh_plugins"
# Also regenerate when the plugin clones are gone (e.g. ~/.cache was wiped):
# the static file would otherwise source missing files and load nothing.
if [[ ! ${zsh_plugins}.zsh -nt ${zsh_plugins}.txt ||
      ! -d ${ANTIDOTE_HOME:-${XDG_CACHE_HOME:-$HOME/.cache}/antidote} ]]; then
	if [[ -r /usr/share/zsh-antidote/antidote.zsh ]]; then
		source /usr/share/zsh-antidote/antidote.zsh
		# Swap the file in only on success, so a failed clone (offline) can't
		# leave a truncated file that looks up to date.
		if antidote bundle <${zsh_plugins}.txt >|${zsh_plugins}.zsh.tmp; then
			mv -f ${zsh_plugins}.zsh.tmp ${zsh_plugins}.zsh
		else
			rm -f ${zsh_plugins}.zsh.tmp
		fi
	else
		print -P "%F{yellow}antidote not found — install with: yay -S zsh-antidote%f"
	fi
fi
[[ -r ${zsh_plugins}.zsh ]] && source ${zsh_plugins}.zsh
unset zsh_plugins
# Keep the `antidote` command available (e.g. `antidote update`) without
# loading it up front: lazily autoload it from the package's functions dir.
if [[ -d /usr/share/zsh-antidote/functions ]] && (( ! $+functions[antidote] )); then
	fpath+=(/usr/share/zsh-antidote/functions)
	autoload -Uz antidote
fi
# Fallback: if the plugins couldn't load, still get plain completion.
if (( ! $+functions[compdef] )); then
	autoload -Uz compinit && compinit -d "${XDG_CACHE_HOME:-$HOME/.cache}/zsh/zcompdump-$ZSH_VERSION"
fi

# ---- settings that run AFTER plugins load --------------------------------
for f in "$ZDOTDIR"/conf.d/{completion,aliases}.zsh; do
	[[ -r $f ]] && source "$f"
done

# Optional machine-local overrides (create local.zsh if needed)
[[ -r "$ZDOTDIR/local.zsh" ]] && source "$ZDOTDIR/local.zsh"
unset f

# General shell options
#setopt auto_cd              # type a directory name to cd into it
setopt auto_pushd           # cd pushes onto the dir stack
setopt pushd_ignore_dups
setopt pushd_silent
setopt interactive_comments # allow # comments at the prompt
setopt no_beep
setopt extended_glob
setopt complete_in_word
setopt always_to_end
unsetopt flow_control       # free up Ctrl-S / Ctrl-Q

# Simple prompt
# Git branch read straight from .git in pure zsh, instead of vcs_info, which
# forks git several times per prompt (~13 ms inside a repo vs ~0.1 ms here).
# Shows ` branch`, ` <short sha>` when detached, and `|rebase` etc. mid-operation.
typeset -g _git_prompt=
function _git_prompt_update() {
	_git_prompt=
	local dir=$PWD gitdir line ref action
	while :; do                       # walk up to the nearest .git
		if [[ -d $dir/.git ]]; then
			gitdir=$dir/.git; break
		elif [[ -f $dir/.git ]]; then # worktree / submodule: "gitdir: <path>"
			IFS= read -r line <$dir/.git || return
			gitdir=${line#gitdir: }
			[[ $gitdir == /* ]] || gitdir=$dir/$gitdir
			break
		fi
		[[ $dir == / ]] && return
		dir=${dir:h}
	done
	IFS= read -r line <$gitdir/HEAD 2>/dev/null || return

	if [[ -d $gitdir/rebase-merge ]]; then
		action=rebase; IFS= read -r line <$gitdir/rebase-merge/head-name
	elif [[ -d $gitdir/rebase-apply ]]; then
		[[ -f $gitdir/rebase-apply/applying ]] && action=am || action=rebase
		[[ -r $gitdir/rebase-apply/head-name ]] && IFS= read -r line <$gitdir/rebase-apply/head-name
	elif [[ -f $gitdir/MERGE_HEAD ]];       then action=merge
	elif [[ -f $gitdir/CHERRY_PICK_HEAD ]]; then action=cherry-pick
	elif [[ -f $gitdir/REVERT_HEAD ]];      then action=revert
	elif [[ -f $gitdir/BISECT_LOG ]];       then action=bisect
	fi

	case $line in
		*refs/heads/.invalid) # reftable repo: HEAD file is a stub, ask git
			ref=$(command git symbolic-ref --short -q HEAD 2>/dev/null \
				|| command git rev-parse --short -q HEAD 2>/dev/null) ;;
		'ref: '*)   ref=${${line#ref: }#refs/heads/} ;;
		refs/*)     ref=${line#refs/heads/} ;;   # head-name during a rebase
		*)          ref=${line[1,7]} ;;          # detached HEAD
	esac
	[[ -n $ref ]] || return
	# Branch names may contain % — escape it so the prompt prints it literally.
	_git_prompt=" %F{magenta}${ref//\%/%%}%f${action:+|%F{yellow\}$action%f}"
}
autoload -Uz add-zsh-hook
add-zsh-hook precmd _git_prompt_update   # (dedupes if .zshrc is re-sourced)
setopt prompt_subst
# Symbol is green/red by last exit status; vi-mode.zsh swaps in (n)/(v)
# while in normal/visual mode.
_prompt_sym='%(?.%F{green}.%F{red})$%f'
PROMPT='%1~${_git_prompt} ${_vi_mode_ind:-$_prompt_sym} '

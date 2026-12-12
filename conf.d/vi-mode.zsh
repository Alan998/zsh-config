# Vi mode — plain zsh, no plugin.
# Loaded BEFORE plugins so `main` is already the viins keymap when fzf-tab
# binds Tab, and so autosuggestions/highlighting wrap the widgets defined here.
bindkey -v

# Esc → normal mode after 10 ms. (KEYTIMEOUT is how long zle waits to see if
# a key starts a longer binding; Esc prefixes arrow-key escape sequences.)
# Note: avoid multi-key bindings in normal mode like `cs`/`ds` — the async
# work done by autosuggestions / syntax highlighting cuts that wait short,
# so they only fire if typed near-instantly. Surround below avoids this.
KEYTIMEOUT=1

# Naming: widgets bound to keys must NOT start with `_` (e.g. use
# `zle -N vi-edit-line _vi_edit_line`). zsh-autosuggestions skips widgets named
# `_*`, so after such a key the suggestion isn't updated and loses its colour.

# ---- Cursor shape: beam in insert, block in normal -------------------------
autoload -Uz add-zle-hook-widget add-zsh-hook
function _vi_cursor_update() {
	[[ $KEYMAP == vicmd ]] && print -n '\e[2 q' || print -n '\e[6 q'
}
add-zle-hook-widget keymap-select _vi_cursor_update
add-zle-hook-widget line-init     _vi_cursor_update   # each prompt starts in insert
# Hand programs (vim, less, ...) the terminal's default cursor
function _vi_cursor_reset() { print -n '\e[0 q' }
add-zsh-hook preexec _vi_cursor_reset

# ---- Prompt mode indicator: (n) normal, (v) visual, $ insert ----------------
# Visual mode doesn't fire keymap-select, so check before every redraw and
# only redraw the prompt when the mode actually changed.
typeset -g _vi_mode_ind=
function _vi_mode_update() {
	local ind=
	if [[ $KEYMAP == vicmd ]]; then
		(( REGION_ACTIVE )) && ind='%F{cyan}(v)%f' || ind='%F{yellow}(n)%f'
	fi
	[[ $ind == $_vi_mode_ind ]] && return
	_vi_mode_ind=$ind
	zle reset-prompt
}
add-zle-hook-widget line-pre-redraw _vi_mode_update
function _vi_mode_reset() { _vi_mode_ind= }   # new prompt starts in insert
add-zsh-hook precmd _vi_mode_reset

# ---- Insert mode: emacs-style conveniences ---------------------------------
bindkey -M viins '^?' backward-delete-char   # Backspace past where insert began
bindkey -M viins '^H' backward-delete-char
bindkey -M viins '^W' backward-kill-word
bindkey -M viins '^U' backward-kill-line
bindkey -M viins '^K' kill-line
bindkey -M viins '^A' beginning-of-line
bindkey -M viins '^E' end-of-line
bindkey -M viins '^Y' yank

# Home / End / Delete in both modes (both escape-code variants)
for km in viins vicmd; do
	bindkey -M $km '^[[H'  beginning-of-line
	bindkey -M $km '^[OH'  beginning-of-line
	bindkey -M $km '^[[F'  end-of-line
	bindkey -M $km '^[OF'  end-of-line
	bindkey -M $km '^[[3~' delete-char
done

# Right arrow: move right; at the end of the line it accepts the whole
# autosuggestion (autosuggest treats forward-char as an accept widget).
# Don't bind autosuggest-accept directly: mid-line it does nothing.
bindkey -M viins '^[[C' forward-char
bindkey -M viins '^[OC' forward-char

# Alt+Right → accept one word of the suggestion; Alt+Left → back one word
# (^[[1;3C/D are bound with the other modified keys below)
bindkey -M viins '^[^[[C'  forward-word
bindkey -M viins '^[^[[D'  backward-word

# Ctrl-P / Ctrl-N (insert) and k / j (normal): prefix-search history
autoload -Uz up-line-or-beginning-search down-line-or-beginning-search
zle -N up-line-or-beginning-search
zle -N down-line-or-beginning-search
bindkey -M viins '^P' up-line-or-beginning-search
bindkey -M viins '^N' down-line-or-beginning-search
bindkey -M vicmd 'k'  up-line-or-beginning-search
bindkey -M vicmd 'j'  down-line-or-beginning-search

# Modified keys: Shift/Alt/Ctrl + arrows, Home, End, Delete (^[[1;<mod>X), and
# PageUp/PageDown/Insert. Plain zsh vi mode leaves these unbound, so insert
# mode reads their leading Esc as "go to normal mode" and runs the rest as
# normal-mode commands (Shift+Left even deleted text via the trailing `D`).
# Ctrl/Alt+Left/Right move by word, Shift+Left/Right by character.
for km in viins vicmd; do
	for mod in {2..8}; do
		bindkey -M $km "^[[1;${mod}D" backward-word
		bindkey -M $km "^[[1;${mod}C" forward-word
		bindkey -M $km "^[[1;${mod}A" up-line-or-beginning-search
		bindkey -M $km "^[[1;${mod}B" down-line-or-beginning-search
		bindkey -M $km "^[[1;${mod}H" beginning-of-line
		bindkey -M $km "^[[1;${mod}F" end-of-line
		bindkey -M $km "^[[3;${mod}~" delete-char
	done
	bindkey -M $km '^[[1;2D' backward-char
	bindkey -M $km '^[[1;2C' forward-char
	for k in '^[[2~' '^[[5~' '^[[6~'; do      # Insert, PageUp, PageDown: no-op
		bindkey -M $km $k redisplay
	done
done
unset km mod k

# ---- Text objects: ci" da( yi{ … (iw/aw/iW/aW are built in) ----------------
autoload -Uz select-bracketed select-quoted
zle -N select-bracketed
zle -N select-quoted
for km in viopp visual; do
	for c in {a,i}${(s..)^:-'()[]{}<>bB'}; do
		bindkey -M $km -- $c select-bracketed
	done
	for c in {a,i}${(s..)^:-\'\"\`\|,./:;=+@}; do
		bindkey -M $km -- $c select-quoted
	done
done
unset km c

# ---- Surround: ds" cs"' ysiw" and S" in visual mode ------------------------
# Done like vim-surround: `s` is an operator-pending "motion", so d/c/y run
# as normal and no multi-key timeout is involved. (Normal-mode bindings like
# `ds` don't work reliably: async plugin work cuts zle's wait for key 2.)
#
# How it works: d/c/y are thin wrappers that record which operator is pending.
# The `s` "motion" only flags that a surround was requested and fails, which
# cancels the operator (zle rolls back anything done inside a motion). The
# wrapper then performs the surround edit once the operator has returned.
function _vi_operator() {        # $1 = delete | change | yank
	typeset -g _vi_pending_op=$1 _vi_surround_todo=
	zle .vi-$1                   # inherits any count (3dw)
	local ret=$?
	_vi_pending_op=
	if [[ -n $_vi_surround_todo ]]; then
		local todo=$_vi_surround_todo
		_vi_surround_todo=
		case $todo in
			yank) _vi_wrap_change ;;          # ysiw"
			*)    _vi_surround_edit $todo ;;  # ds"  cs"'
		esac
		return
	fi
	return ret
}
for op key in delete d change c yank y; do
	functions[_vi_op_$op]="_vi_operator $op"
	zle -N vi-op-$op _vi_op_$op
	bindkey -M vicmd $key vi-op-$op   # (dd/cc/yy still work: zle sees the same widget twice)
done
unset op key
function _vi_surround_opp() {
	[[ -n $_vi_pending_op ]] && _vi_surround_todo=$_vi_pending_op
	return 1
}

typeset -gA _vi_pairs=( '(' ')' '[' ']' '{' '}' '<' '>' )   # open → close
typeset -gA _vi_rpairs=( ')' '(' ']' '[' '}' '{' '>' '<' )  # close → open
# Select "a<ch>" (delimiters included) around the cursor: MARK..CURSOR.
function _vi_select_around() {
	MARK=$CURSOR
	if [[ -n $_vi_pairs[$1] || -n $_vi_rpairs[$1] || $1 == [bB] ]]; then
		select-bracketed "a$1"
	else
		select-quoted "a$1"
	fi
}
# Opening/closing text for a new delimiter, vim-surround style:
# an opening bracket adds inner spaces, a closing one doesn't.
function _vi_delims() {
	if [[ -n $_vi_pairs[$1] ]]; then
		reply=("$1 " " $_vi_pairs[$1]")
	elif [[ -n $_vi_rpairs[$1] ]]; then
		reply=("$_vi_rpairs[$1]" "$1")
	else
		reply=("$1" "$1")
	fi
}
# ds<ch> / cs<old><new>
function _vi_surround_edit() {   # $1 = delete | change
	local ch new
	local -i cur=CURSOR start end
	local -a reply=('' '')
	read -k 1 ch && [[ $ch != $'\e' ]] || return 1
	_vi_select_around "$ch" || { CURSOR=cur; return 1 }
	start=MARK end=CURSOR        # BUFFER[start+1] / BUFFER[end] are the delimiters
	CURSOR=cur
	if [[ $1 == change ]]; then
		read -k 1 new && [[ $new != $'\e' ]] || return 1
		_vi_delims "$new"
	fi
	BUFFER[end]=$reply[2]        # closing first so `start` stays valid
	BUFFER[start+1]=$reply[1]
	CURSOR=start
}
# ys<motion><ch> / visual S<ch>: cut the text with vi-change (reads the
# motion, or takes the selection), then put it back wrapped. Esc cancels.
function _vi_wrap_change() {
	local save=$CUTBUFFER new text
	local -a reply
	zle .vi-change || return 1   # now in insert mode where the text was
	text=$CUTBUFFER CUTBUFFER=$save
	if ! read -k 1 new || [[ $new == $'\e' ]]; then
		LBUFFER+=$text; zle .vi-cmd-mode; return 1
	fi
	_vi_delims "$new"
	LBUFFER+=$reply[1]$text$reply[2]
	zle .vi-cmd-mode
}
function _vi_surround_visual() { _vi_wrap_change }
zle -N vi-surround-motion _vi_surround_opp
zle -N vi-surround-visual _vi_surround_visual
bindkey -M viopp  's' vi-surround-motion
bindkey -M visual 'S' vi-surround-visual

# ---- vv: edit the command line in $EDITOR ----------------------------------
# (With a selection active, edit-command-line edits only the selection, so
# clear it first: after `v` that would be just the character under the cursor.)
autoload -Uz edit-command-line
zle -N edit-command-line
function _vi_edit_line() { REGION_ACTIVE=0; zle edit-command-line }
zle -N vi-edit-line _vi_edit_line
bindkey -M visual 'v' vi-edit-line

# ---- Ctrl-A / Ctrl-X in normal mode: increment / decrement number ----------
autoload -Uz incarg
zle -N incarg
function _vi_decarg() { zle incarg -n $(( -${NUMERIC:-1} )) }
zle -N vi-decrement _vi_decarg
bindkey -M vicmd '^A' incarg
bindkey -M vicmd '^X' vi-decrement

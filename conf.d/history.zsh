# History — stored under $XDG_STATE_HOME instead of $HOME
HISTFILE="${XDG_STATE_HOME:-$HOME/.local/state}/zsh/history"
[[ -d ${HISTFILE:h} ]] || mkdir -p "${HISTFILE:h}"
HISTSIZE=50000
SAVEHIST=10000

setopt extended_history       # save timestamps
setopt share_history          # share across sessions (implies inc_append)
setopt hist_expire_dups_first
setopt hist_ignore_dups
setopt hist_ignore_all_dups
setopt hist_find_no_dups
setopt hist_ignore_space      # prefix a command with a space to keep it out
setopt hist_reduce_blanks
setopt hist_verify            # show !! expansions before running

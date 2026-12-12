export ZDOTDIR="$HOME/.config/zsh"
export EDITOR=nvim
typeset -U path                  # drop duplicate PATH entries
path=("$HOME/.local/bin" $path)  # same as PATH="$HOME/.local/bin:$PATH"

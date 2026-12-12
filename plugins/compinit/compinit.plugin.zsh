# Initialise the completion system with a cached dump in $XDG_CACHE_HOME.
# Full rebuild at most once every 24h; otherwise skip the security check (-C).
() {
  setopt local_options extended_glob
  local zcompdump="${XDG_CACHE_HOME:-$HOME/.cache}/zsh/zcompdump-$ZSH_VERSION"
  [[ -d ${zcompdump:h} ]] || mkdir -p "${zcompdump:h}"

  autoload -Uz compinit
  if [[ ! -e $zcompdump || -n $zcompdump(#qN.mh+24) ]]; then
    compinit -d "$zcompdump"
    # compinit doesn't rewrite an up-to-date dump, so bump its mtime;
    # otherwise every shell after the first 24h would do a full compinit.
    touch "$zcompdump"
  else
    compinit -C -d "$zcompdump"
  fi

  # Compile the dump in the background for faster loads
  if [[ ! -e $zcompdump.zwc || $zcompdump -nt $zcompdump.zwc ]]; then
    { zcompile "$zcompdump" } &!
  fi
}

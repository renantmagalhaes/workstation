# Local styles must follow Oh My Zsh's lib/completion.zsh.
zstyle ':completion:*' matcher-list 'm:{a-zA-Z}={A-Za-z}'
zstyle ':completion:*' rehash true
zstyle ':completion:*' list-colors ${(s.:.)LS_COLORS}
zstyle ':completion:*' completer _expand _complete _ignored _approximate
zstyle ':completion:*' accept-exact '*(N)'
zstyle ':completion:*' use-cache on
zstyle ':completion:*' cache-path "$ZSH_CACHE_DIR/zcache"
zstyle ':completion:*:git-checkout:*' sort false
zstyle ':completion:*:descriptions' format '[%d]'

if (( $+functions[fzf-tab-complete] )); then
  zstyle ':completion:*:*:*:*:*' menu no
  zstyle ':fzf-tab:complete:cd:*' fzf-preview 'lsd -a --tree --depth=1 -- "$realpath" 2>/dev/null || command ls -la -- "$realpath"'
  zstyle ':fzf-tab:*' prefix '·'
  zstyle ':fzf-tab:*' switch-group '<' '>'
else
  zstyle ':completion:*:*:*:*:*' menu select=2
fi
# Restore directory completion for the custom cd wrapper.
(( $+functions[compdef] )) && compdef _cd cd

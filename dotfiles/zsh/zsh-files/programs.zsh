# Set defaults before Oh My Zsh loads the fzf plugin.
export FZF_DEFAULT_OPTS='--height 50% --inline-info --border --ignore-case --color=fg:#f8f8f2,hl:#bd93f9 --color=fg+:#f8f8f2,bg+:#44475a,hl+:#bd93f9 --color=info:#9cf598,prompt:#7499f7,pointer:#ffb86c --color=marker:#ffb86c,spinner:#9cf598,header:#6272a4'
export NIXPKGS_ALLOW_UNFREE=1

if check_cmd dircolors; then
    eval "$(dircolors -b)"
fi

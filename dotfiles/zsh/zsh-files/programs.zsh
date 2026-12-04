# FZF color scheme (transparent bg)
export FZF_DEFAULT_OPTS='--height 50% --inline-info --border --ignore-case --color=fg:#f8f8f2,hl:#bd93f9 --color=fg+:#f8f8f2,bg+:#44475a,hl+:#bd93f9 --color=info:#9cf598,prompt:#7499f7,pointer:#ffb86c --color=marker:#ffb86c,spinner:#9cf598,header:#6272a4'

#NIX
export NIXPKGS_ALLOW_UNFREE=1

command -v lsd > /dev/null && \
alias ls='lsd --group-dirs first' && \
alias tree='lsd --tree'


### CAT & LESS ###
command -v bat > /dev/null && \
	alias bat='bat --style=plain --theme=OneHalfDark' && \
	alias cat='bat --pager=never' && \
	alias less='bat' && \
    alias tailf="tail -f $1 | bat --paging=never -l log" && \
    function gitd() {
    git diff --name-only --relative --diff-filter=d | xargs bat --diff
    }

# colorize ls
if check_cmd dircolors; then
    eval "$(dircolors -b)"
fi

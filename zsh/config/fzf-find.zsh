autoload -Uz add-zsh-hook chpwd_recent_dirs chpwd_recent_filehandler

() {
  local state=${XDG_STATE_HOME:-$HOME/.local/state}/zsh
  mkdir -p $state
  zstyle ':chpwd:*' recent-dirs-file $state/recent-dirs
  zstyle ':chpwd:*' recent-dirs-max 200
}
add-zsh-hook chpwd chpwd_recent_dirs

fzf-find-dir() {
  local dir
  for dir in "$@"; do
    print -r -- "${dir/#$HOME/~}"$'\t'"$dir"
  done |
  fzf --no-multi --scheme=path --delimiter='\t' --with-nth=1 \
    --preview "$FZF_TREE_COMMAND {2} | head -200" |
  cut -f2
}

fzf-find-cd() {
  if [[ -z $1 ]]; then
    zle reset-prompt
    return
  fi
  zle push-line
  BUFFER="builtin cd -- ${(q)1}"
  zle accept-line
  zle reset-prompt
}

fzf-find-project-widget() {
  fzf-find-cd "$(fzf-find-dir ~/dotfiles ~/{src,lab,lib}/*(N-/))"
}

fzf-find-recent-widget() {
  local -a reply dirs
  local dir
  chpwd_recent_filehandler
  for dir in $reply; do
    [[ -d $dir && $dir != $PWD ]] && dirs+=($dir)
  done
  fzf-find-cd "$(fzf-find-dir $dirs)"
}

fzf-find-text-widget() {
  local search='rg --line-number --column --no-heading --color=always'
  search+=' --smart-case -- {q}'
  local reload="reload:sleep 0.1; [ -n {q} ] && $search || true"
  local match
  match=$(: | fzf --no-multi --ansi --disabled --delimiter=: \
    --bind "change:$reload" \
    --preview 'bat -f --style=numbers --highlight-line {2} -- {1}' \
    --preview-window '+{2}/2')
  if [[ -n $match ]]; then
    local -a fields=("${(@s.:.)match}")
    zle push-line
    BUFFER="nvim +${fields[2]} -- ${(q)fields[1]}"
    zle accept-line
  fi
  zle reset-prompt
}

() {
  local name
  for name in project recent text; do
    zle -N fzf-find-$name-widget
  done
}

bindkey '^fp' fzf-find-project-widget
bindkey '^fr' fzf-find-recent-widget
bindkey '^fd' fzf-cd-widget
bindkey '^fg' fzf-find-text-widget

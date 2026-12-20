typeset -gA which_key_titles which_key_items which_key_footers
typeset -gA which_key_descriptions

which-key() {
  local prefix=$1 title=$2 footer=$3
  shift 3
  local key widget description
  local -a items
  for key widget description in "$@"; do
    bindkey "$prefix$key" $widget
    items+=("$key  $description")
    which_key_descriptions[$widget]="$title: $description"
  done
  which_key_titles[$prefix]=$title
  which_key_items[$prefix]=${(F)items}
  which_key_footers[$prefix]=$footer
  bindkey $prefix which-key-menu
}

which-key-render() {
  local width=22 footer=$which_key_footers[$1]
  local -i columns=$(( COLUMNS > width ? (COLUMNS - 2) / width : 1 ))
  (( columns > 3 )) && columns=3
  local -a items=("${(f)which_key_items[$1]}")
  local -a lines=("$which_key_titles[$1]")
  while (( $#items )); do
    lines+=("${(j::)${(@r:width:)items[1,columns]}}")
    items=("${(@)items[columns+1,-1]}")
  done
  [[ -n $footer ]] && lines+=('' $footer)
  REPLY=" ${(pj:\n :)lines}"
}

which-key-menu() {
  local prefix=$KEYS key rest REPLY
  which-key-render ${(V)prefix}
  zle -M $REPLY
  zle -R
  read -k 1 key
  while (( PENDING )); do
    read -k 1 rest
    key+=$rest
  done
  zle -M ''
  zle -R
  [[ -n $key && $key != $'\e'* ]] || return 0
  local -a binding=(${(z)"$(bindkey -- "$prefix$key")"})
  [[ $binding[-1] == undefined-key ]] || zle $binding[-1]
}
zle -N which-key-menu

which-key '^F' 'find' 'without prefix: <C-t> files, <C-r> command history' \
  p fzf-find-project-widget 'projects' \
  r fzf-find-recent-widget 'recent dirs' \
  d fzf-cd-widget 'dirs below' \
  g fzf-find-text-widget 'text in files' \
  k fzf-find-key-widget 'keys' \
  c fzf-find-command-widget 'commands'

which-key '^G' 'git' '' \
  f fzf-git-file-widget 'changed files' \
  b fzf-git-branch-widget 'branches' \
  t fzf-git-tag-widget 'tags' \
  h fzf-git-hash-widget 'commits' \
  r fzf-git-remote-widget 'remotes' \
  l fzf-git-history-widget 'file history' \
  s fzf-git-search-widget 'past code' \
  o fzf-git-reflog-widget 'reflog' \
  z fzf-git-stash-widget 'stashes'

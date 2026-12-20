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

fzf-find-key-name() {
  local key=$1 name=
  local -A special=(
    '^[[A' '<Up>' '^[[B' '<Down>' '^[[C' '<Right>' '^[[D' '<Left>'
    '^[OA' '<Up>' '^[OB' '<Down>' '^[OC' '<Right>' '^[OD' '<Left>'
    '^[[H' '<Home>' '^[[F' '<End>' '^[OH' '<Home>' '^[OF' '<End>'
    '^[[Z' '<S-Tab>' '^[[3~' '<Del>' '^[[3;5~' '<C-Del>'
    ' ' '<Space>'
  )
  if [[ -n $special[$key] ]]; then
    REPLY=$special[$key]
    return
  fi
  while [[ -n $key ]]; do
    case $key in
      '^['*) name+='<Esc>'; key=${key[3,-1]} ;;
      '^?'*) name+='<BS>'; key=${key[3,-1]} ;;
      '^I'*) name+='<Tab>'; key=${key[3,-1]} ;;
      '^M'*) name+='<CR>'; key=${key[3,-1]} ;;
      '^'?*) name+="<C-${(L)key[2]}>"; key=${key[3,-1]} ;;
      *) name+=$key[1]; key=${key[2,-1]} ;;
    esac
  done
  REPLY=$name
}

fzf-find-keys() {
  local mode keymap line key widget description REPLY
  for mode keymap in insert main normal vicmd; do
    for line in "${(@f)$(bindkey -M $keymap)}"; do
      widget=${line##* }
      key=${${line% *}#\"}
      key=${key%\"}
      [[ $line == *'"-"'* ]] && continue
      case $widget in
        self-insert|undefined-key|digit-argument) continue ;;
        bracketed-paste|which-key-menu) continue ;;
      esac
      fzf-find-key-name $key
      description=${which_key_descriptions[$widget]:-${widget//-/ }}
      print -r -- "${(r:12:)REPLY} ${(r:7:)mode} $description"$'\t'$widget
    done
  done
}

fzf-find-key-widget() {
  local widget
  widget=$(
    fzf-find-keys |
    fzf --no-multi --delimiter='\t' --with-nth=1 --tiebreak=begin \
      --no-hscroll |
    cut -f2
  )
  zle reset-prompt
  [[ -z $widget ]] || zle $widget
}

fzf-find-command-entry() {
  local name=$1 type=$2 detail=${3//[$'\t\n']/ } shown=$4
  local label=$name
  (( $#name < 24 )) && label=${(r:24:)name}
  label+=" ${(r:8:)type} ${shown:+$detail}"
  print -r -- "$label"$'\t'"$name"$'\t'"$type"$'\t'"$detail"
}

fzf-find-commands() {
  local name
  for name in ${(ko)aliases}; do
    fzf-find-command-entry "$name" alias "$aliases[$name]" shown
  done
  for name in ${(ko)functions[(I)[^_]*]}; do
    fzf-find-command-entry "$name" function "$functions_source[$name]"
  done
  for name in ${(ko)builtins}; do
    fzf-find-command-entry "$name" builtin
  done
  for name in ${(ko)commands}; do
    fzf-find-command-entry "$name" command "$commands[$name]"
  done
}

fzf-find-command-widget() {
  local preview='
    case {3} in
      alias) printf "%s\n" {4} ;;
      function) rg -F -A 40 --color=never -- {2}"()" {4} ||
        echo "defined in "{4} ;;
      builtin) man zshbuiltins | col -bx |
        awk -v name={2} "/^      ? ?[^ ]/ { show = (\$1 == name) } show" ;;
      command) echo {4}; echo
        man {2} 2>/dev/null | col -bx ;;
    esac'
  local name
  name=$(
    fzf-find-commands |
    fzf --no-multi --delimiter='\t' --with-nth=1 --tiebreak=begin \
      --no-hscroll \
      --preview "$preview" |
    cut -f2
  )
  [[ -n $name ]] && LBUFFER+="$name "
  zle reset-prompt
}

() {
  local name
  for name in project recent text key command; do
    zle -N fzf-find-$name-widget
  done
}

# util
inside-git-repository() {
  git rev-parse HEAD > /dev/null 2>&1
}

join-lines() {
  local item
  while read item; do
    echo -n "${(q)item} "
  done
}

fzf-down() {
  fzf-tmux --height 50% "$@" --border
}

# helpers

fzf-git-file() {
  inside-git-repository || return
  git -c color.status=always status --short |
  fzf-down -m --ansi --nth 2..,.. \
    --preview '(git diff --color=always -- {-1} | sed 1,4d; cat {-1}) | head -500' |
  cut -c4- | sed 's/.* -> //'
}

fzf-git-branch() {
  inside-git-repository || return
  git branch -a --color=always | grep -v '/HEAD\s' | sort |
  fzf-down --ansi --multi --tac --preview-window right:70% \
    --preview 'git log --oneline --graph --date=short --pretty="format:%C(auto)%cd %h%d %s" $(sed s/^..// <<< {} | cut -d" " -f1) | head -'$LINES |
  sed 's/^..//' | cut -d' ' -f1 |
  sed -E 's#^remotes/([^/]+/)?##'
}

fzf-git-tag() {
  inside-git-repository || return
  git tag --sort -version:refname |
  fzf-down --multi --preview-window right:70% \
    --preview 'git show --color=always {} | head -'$LINES
}

fzf-git-hash() {
  inside-git-repository || return
  git log --date=short --format="%C(green)%C(bold)%cd %C(auto)%h%d %s (%an)" --graph --color=always |
  fzf-down --ansi --no-sort --reverse --multi --bind 'ctrl-s:toggle-sort' \
    --header 'Press CTRL-S to toggle sort' \
    --preview 'grep -o "[a-f0-9]\{7,\}" <<< {} | xargs git show --color=always | head -'$LINES |
  grep -o "[a-f0-9]\{7,\}"
}

fzf-git-remote() {
  inside-git-repository || return
  git remote -v | awk '{print $1 "\t" $2}' | uniq |
  fzf-down --tac \
    --preview 'git log --oneline --graph --date=short --pretty="format:%C(auto)%cd %h%d %s" {1} | head -200' |
  cut -d$'\t' -f1
}

fzf-git-search() {
  inside-git-repository || return
  local query
  query=$(: | fzf-down --print-query --info hidden --prompt 'Past code> ')
  [[ -n $query ]] || return
  git log HEAD --branches --remotes -S$query --date=short --color=always \
    --format='%C(green)%cd %C(yellow)%h%C(reset) %s (%an)' |
  GIT_SEARCH=$query fzf --height 50% --border --ansi --no-sort --multi \
    --header "Commits that added or removed: $query" \
    --preview 'git log -1 -p --color=always -S"$GIT_SEARCH" {2}' |
  awk '{ print $2 }'
}

fzf-git-stash() {
  inside-git-repository || return
  git stash list --color=always \
    --format='%C(yellow)%gd %C(green)(%cr)%C(reset) %s' |
  fzf-down --ansi --no-sort --multi \
    --preview 'git stash show -p --include-untracked --color=always {1}' |
  cut -d' ' -f1
}

fzf-git-reflog() {
  inside-git-repository || return
  git reflog --date=relative --color=always \
    --format='%C(yellow)%h %C(green)%gd%C(reset) %gs' |
  fzf-down --ansi --no-sort --multi \
    --preview 'git show --color=always {1}' |
  cut -d' ' -f1
}

fzf-git-file-log() {
  git -c core.quotePath=false --literal-pathspecs log --follow --name-only \
    --date=short --color=always \
    --format='%x01%C(green)%cd %C(yellow)%h%C(reset) %s (%an)%x09%h' -- $1 |
  awk '/^\001/ { commit = substr($0, 2); next } NF { print commit "\t" $0 }'
}

fzf-git-history() {
  inside-git-repository || return
  local file
  file=$(
    git -c core.quotePath=false ls-files |
    fzf-down --no-multi --scheme=path --prompt 'File> ' \
      --preview 'git log --oneline --color=always --follow -- {} | head -200'
  )
  [[ -n $file ]] || return
  fzf-git-file-log $file |
  fzf-down --ansi --no-sort --multi --delimiter='\t' --with-nth=1 \
    --preview 'git show --color=always {2} -- ":(top,literal)"{3}' |
  cut -f2
}

# widgets
define-fzf-git-widget() {
  eval "${1}-widget() { local result=\$($1 | join-lines); zle reset-prompt; LBUFFER+=\$result }"
  eval "zle -N ${1}-widget"
}

define-fzf-git-widget fzf-git-file
define-fzf-git-widget fzf-git-branch
define-fzf-git-widget fzf-git-tag
define-fzf-git-widget fzf-git-hash
define-fzf-git-widget fzf-git-remote
define-fzf-git-widget fzf-git-search
define-fzf-git-widget fzf-git-stash
define-fzf-git-widget fzf-git-reflog
define-fzf-git-widget fzf-git-history

unset -f define-fzf-git-widget

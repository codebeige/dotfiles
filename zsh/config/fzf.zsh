# Config
# ------
function () {
  local bindings=(
    ctrl-a:toggle-all
    ctrl-b:preview-page-up
    ctrl-f:preview-page-down
  )
  local opts=(
    --height=40%
    --layout=reverse
    --border
    --multi
    --bind=${(j:,:)bindings}
  )
  export FZF_DEFAULT_OPTS=$opts[*]
}

if (( $+commands[fd] )); then
  export FZF_DEFAULT_COMMAND='fd --type f --hidden --follow --exclude .git'
  export FZF_CTRL_T_COMMAND='fd --hidden --follow --exclude .git'
  export FZF_ALT_C_COMMAND='fd --type d --hidden --follow --exclude .git'
elif (( $+commands[rg] )); then
  export FZF_DEFAULT_COMMAND='rg --files --hidden --glob "!.git/*"'
fi

if (( $+commands[tree] )); then
  export FZF_TREE_COMMAND='tree -C -L 2'
  export FZF_ALT_C_OPTS="--preview '$FZF_TREE_COMMAND {} | head -200'"
fi

# Auto-completion
# ---------------
[[ $- == *i* ]] && source "$(brew --prefix)/opt/fzf/shell/completion.zsh" 2> /dev/null

# Key bindings
# ------------
source "$(brew --prefix)/opt/fzf/shell/key-bindings.zsh"
bindkey '^o' fzf-cd-widget

(local dir (require :lib.dir))

(fn init-buffer [{: buf}]
  (let [which-key (require :which-key)
        nx [:n :x]]
    (which-key.add
      {1 [{1 "<C-l>" 2 "<Plug>(nvim-dir-reload)" :desc "Reload directory"}
          {1 "gh" 2 dir.toggle-hidden :desc "Toggle dotfiles"}
          {1 "." 2 #(dir.cmdline-with-entries) :mode nx
           :desc "Command line with entries"}
          {1 "!" 2 dir.shell-with-entries :mode nx
           :desc "Shell command with entries"}
          {1 "<C-r><C-f>" 2 dir.entry-under-cursor :mode :c
           :expr true :replace_keycodes false
           :desc "Insert entry under cursor"}
          {1 "y." 2 dir.yank-relative :mode nx :desc "Yank relative paths"}
          {1 "gy." 2 dir.yank-absolute :mode nx :desc "Yank absolute paths"}
          {1 "~" 2 dir.home :desc "Open home directory"}
          {1 "%" 2 dir.new-file :desc "New file"}
          {1 "d" 2 dir.new-directory :desc "New directory"}
          {1 "D" 2 dir.delete-entries :mode nx :desc "Delete entries"}
          {1 "R" 2 dir.rename-entry :desc "Rename entry"}]
       :buffer buf
       :silent true
       :nowait true}))
  nil)

(fn setup []
  (set vim.g.dir_hide_dotfiles true)
  (set vim.g.dir_navbar_width 30)

  (let [which-key (require :which-key)]
    (which-key.add
      [{1 "-" 2 dir.up :expr true :remap true :desc "Open parent directory"}
       {1 "<Leader>-" :group "parent directory"}
       {1 "<Leader>-v" 2 (dir.up-in :vsplit) :desc "In vertical split"}
       {1 "<Leader>-x" 2 (dir.up-in :split) :desc "In horizontal split"}
       {1 "<Leader>-t" 2 (dir.up-in "tab split") :desc "In new tab"}
       {1 "<Leader>--" 2 dir.open-navbar :desc "Navbar"}
       {1 "<Leader>-q" 2 dir.close-navbar :desc "Close navbar"}]))

  (let [group (vim.api.nvim_create_augroup :config.dir {:clear true})]
    (vim.api.nvim_create_autocmd :BufWinEnter {:callback dir.navbar-buffer
                                               : group})
    (vim.api.nvim_create_autocmd :User {:pattern :DirReadPost
                                        :callback #(do (dir.shape-listing $1)
                                                       (dir.unlist $1))
                                        : group})
    (vim.api.nvim_create_autocmd :BufEnter {:callback dir.unlist : group})
    (vim.api.nvim_create_autocmd :FileType {:pattern :directory
                                            :callback init-buffer
                                            : group})))

{: setup}

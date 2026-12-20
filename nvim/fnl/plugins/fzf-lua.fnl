(local history-path
  (vim.fs.joinpath (vim.fn.stdpath :data) "fzf-lua-history"))

(local select-all-unless-selected
  "transform([ $FZF_SELECT_COUNT -gt 0 ] || echo select-all)")

(fn on-create [{: bufnr}]
  (let [opts {:buffer bufnr :nowait true}]
    (vim.keymap.set :t "<C-l>" "<Esc>" opts)
    (vim.keymap.set :t "<C-w>" "<C-w>" opts)))

(fn ui-select-opts [_ items]
  {:no_hide true
   :winopts {:relative :cursor
             :row (if (= (vim.fn.screenrow) 1) 2 1)
             :col 0
             :width 80
             :height (math.min 15 (+ 4 (length items)))
             :preview {:hidden true}}})

(local hunk-header-fixes
  ["/^.\\[1m(old|new|new file) mode /d"
   "/^.\\[1m(similarity index|(rename|copy) (from|to)) /d"
   "s/^(.\\[1m\\+\\+\\+ .*)\\t/\\1/"
   "s/^(.\\[36m@@ -[0-9]+) /\\1,1 /"
   "s/^(.\\[36m@@ -[0-9,]+ \\+[0-9]+) /\\1,1 /"])

(local git-hunks-cmd
  (.. "git --no-pager -c core.quotePath=false diff --color=always"
      " --diff-filter=d {ref1} {ref} {file} | sed -E '"
      (table.concat hunk-header-fixes ";")
      "'"))

(fn config []
  (let [fzf (require :fzf-lua)
        actions (require :fzf-lua.actions)
        which-key (require :which-key)]
    (fzf.setup
      {1 :default
       :defaults {:file_icons false}
       :files {:hidden false}
       :git {:hunks {:cmd git-hunks-cmd}}
       :lsp {:symbols {:symbol_style 3}}
       :fzf_colors true
       :fzf_opts {:--history history-path}
       :winopts {:on_create on-create}
       :keymap {:builtin {1 true
                          :<C-b> :preview-page-up
                          :<C-d> false
                          :<C-f> :preview-page-down
                          :<C-h> :toggle-help
                          :<C-u> false}
                :fzf {1 true
                      :ctrl-a :toggle-all
                      :ctrl-b :preview-page-up
                      :ctrl-d false
                      :ctrl-f :preview-page-down
                      :ctrl-j :next-history
                      :ctrl-k :prev-history
                      :ctrl-n :down
                      :ctrl-p :up
                      :ctrl-q false
                      :ctrl-u :unix-line-discard}}
       :actions {:files {1 true
                         :ctrl-q {:fn actions.file_sel_to_qf
                                  :prefix select-all-unless-selected}
                         :alt-q false}}
       :ui_select ui-select-opts})

    (which-key.add
      [{1 "<Leader>f" :group "find"}
       {1 "<Leader>f<CR>" 2 ":<C-U>FzfLua " :desc "Enter find command..." :silent false}

       {1 "<Leader>f!" 2 "<Cmd>FzfLua command_history<CR>"   :desc "Command history"}
       {1 "<Leader>f/" 2 "<Cmd>FzfLua blines<CR>"            :desc "Fuzzy find in buffer..."}
       {1 "<Leader>fb" 2 "<Cmd>FzfLua buffers<CR>"           :desc "Buffers"}
       {1 "<Leader>fc" 2 "<Cmd>FzfLua colorschemes<CR>"      :desc "Colorschemes"}
       {1 "<Leader>ff" 2 "<Cmd>FzfLua files<CR>"             :desc "Files"}
       {1 "<Leader>fF" 2 "<Cmd>FzfLua files hidden=true<CR>" :desc "Files (including hidden)"}
       {1 "<Leader>fg" 2 "<Cmd>FzfLua live_grep<CR>"         :desc "Search in project"}
       {1 "<Leader>fh" 2 "<Cmd>FzfLua helptags<CR>"          :desc "Help"}
       {1 "<Leader>fj" 2 "<Cmd>FzfLua jumps<CR>"             :desc "Jump history"}
       {1 "<Leader>fk" 2 "<Cmd>FzfLua keymaps<CR>"           :desc "Keymaps"}
       {1 "<Leader>fl" 2 "<Cmd>FzfLua highlights<CR>"        :desc "Highlights"}
       {1 "<Leader>fo" 2 "<Cmd>FzfLua oldfiles<CR>"          :desc "File history"}
       {1 "<Leader>fq" 2 "<Cmd>FzfLua quickfix<CR>"          :desc "Quickfix list"}
       {1 "<Leader>fQ" 2 "<Cmd>FzfLua lgrep_quickfix<CR>"    :desc "Search in quickfix files"}
       {1 "<Leader>fr" 2 "<Cmd>FzfLua resume<CR>"            :desc "Resume previous"}
       {1 "<Leader>ft" 2 "<Cmd>FzfLua builtin<CR>"           :desc "FzfLua pickers"}
       {1 "<Leader>fu" 2 "<Cmd>FzfLua undotree<CR>"          :desc "Undo history"}

       {1 "<Leader>f*" 2 "<Cmd>FzfLua grep_cword<CR>"   :desc "Find word"}
       {1 "<Leader>f*" 2 "<Cmd>FzfLua grep_visual<CR>"  :desc "Find selection" :mode :x}
       {1 "<Leader>fz" 2 "<Cmd>FzfLua grep_project<CR>" :desc "Fuzzy text search"}

       {1 "<Leader>gf" :group "git find"}
       {1 "<Leader>gfb" 2 "<Cmd>FzfLua git_branches<CR>" :desc "Branches"}
       {1 "<Leader>gfc" 2 "<Cmd>FzfLua git_commits<CR>"  :desc "Commits"}
       {1 "<Leader>gff" 2 "<Cmd>FzfLua git_files<CR>"    :desc "Files"}
       {1 "<Leader>gfh" 2 "<Cmd>FzfLua git_bcommits<CR>" :desc "Buffer history"}
       {1 "<Leader>gfi" 2 "<Cmd>FzfLua git_status<CR>"   :desc "Status"}
       {1 "<Leader>gfs" 2 "<Cmd>FzfLua git_stash<CR>"    :desc "Stash"}
       {1 "<Leader>gfu" 2 "<Cmd>FzfLua git_hunks<CR>"    :desc "Uncommitted changes"}])))

{: config}

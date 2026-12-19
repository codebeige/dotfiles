(local close-view
  [:n "gq" "<Cmd>DiffviewClose<CR>" {:desc "Close diffview"}])

(fn close-panel [actions]
  [:n "gq" actions.close {:desc "Close the panel"}])

(fn map-close [buf]
  (when (not (. vim.bo buf :modifiable))
    (vim.keymap.set :n "gq" "<Cmd>DiffviewClose<CR>"
                    {:buffer buf :nowait true :desc "Close diffview"})))

(fn config []
  (let [diffview (require :diffview)
        actions (require :diffview.actions)]
    (diffview.setup
      {:use_icons false
       :hooks {:diff_buf_read map-close}
       :keymaps {:file_panel [close-view]
                 :file_history_panel [close-view]
                 :option_panel [(close-panel actions)]
                 :help_panel [(close-panel actions)]}
       ;; With icons off, diffview still indents files as if a folder icon
       ;; followed the fold sign, leaving them one column right of sibling
       ;; folders. A trailing space on the fold signs restores alignment.
       :signs {:fold_closed " " :fold_open " "}})))

{: config}

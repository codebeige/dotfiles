(fn map-close [buf rhs opts]
  (vim.keymap.set :n "gq" rhs (vim.tbl_extend :error
                                              {:buffer buf
                                               :nowait true
                                               :desc "Close window"}
                                              opts)))

(fn last-window? []
  (and (= 1 (vim.fn.winnr "$")) (= 1 (vim.fn.tabpagenr "$"))))

(fn close-window []
  (if (last-window?) "<Cmd>bdelete<CR>" "<Cmd>close<CR>"))

(fn set-up-pager [{: buf}]
  (map-close buf "q" {:remap true})
  nil)

(fn set-up-window [{: buf}]
  (when (not= "" (. vim.bo buf :buftype))
    (map-close buf close-window {:expr true}))
  nil)

(fn setup []
  (let [group (vim.api.nvim_create_augroup :config.pager {:clear true})]
    (vim.api.nvim_create_autocmd :FileType {:pattern [:checkhealth :man :pager]
                                            :callback set-up-pager
                                            : group})
    (vim.api.nvim_create_autocmd :FileType {:pattern [:help :nvim-pack :qf]
                                            :callback set-up-window
                                            : group})))

{: setup}

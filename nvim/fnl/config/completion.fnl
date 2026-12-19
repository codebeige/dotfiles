(local lsp-source "Fv:lua.require'config.completion'.complete")
(local snippet-source "Fv:lua.require'plugins.snippy'.complete^5")
(local buffer-sources [".^8" "w^5" "b^5"])

(fn skip-buffer-words [buffer]
  (set (. vim.bo buffer :complete)
       (table.concat [lsp-source snippet-source] ",")))

(fn typed-word []
  (let [line (vim.fn.getline ".")]
    (vim.fn.matchstr (line:sub 1 (- (vim.fn.col ".") 1)) "\\k*$")))

(fn complete [find-start base]
  (if (and (= 1 find-start) (= "" (typed-word)))
      -2
      (vim.lsp.omnifunc find-start base)))

(fn menu-info []
  (vim.fn.complete_info [:pum_visible :selected :preview_winid]))

(fn visible? [{: pum_visible}]
  (or (= true pum_visible) (= 1 pum_visible)))

(fn accept []
  (let [info (menu-info)]
    (if (and (visible? info) (= -1 info.selected))
        "<C-n><C-y>"
        "<C-y>")))

(fn scroll-docs [key scroll-key]
  (fn []
    (let [{:preview_winid win} (menu-info)]
      (if (and win (vim.api.nvim_win_is_valid win))
          (vim.api.nvim_win_call
            win
            #(vim.cmd.normal {1 (.. "5" (vim.keycode scroll-key)) :bang true}))
          (vim.api.nvim_feedkeys (vim.keycode key) :n false)))))

(fn lsp-item [item]
  (vim.tbl_get item :user_data :nvim :lsp :completion_item))

(fn sort-text [item]
  (case (lsp-item item)
    {: sortText} sortText
    _ item.word))

(fn source-rank [item]
  (if (vim.tbl_get item :user_data :snippy) 1
      (lsp-item item) 2
      3))

(fn better-match? [a b]
  (let [rank-a (source-rank a)
        rank-b (source-rank b)
        score-a (or a._fuzzy_score 0)
        score-b (or b._fuzzy_score 0)]
    (if (not= rank-a rank-b) (< rank-a rank-b)
        (not= score-a score-b) (< score-b score-a)
        (< (sort-text a) (sort-text b)))))

(fn enable-lsp [{: buf : data}]
  (let [client (vim.lsp.get_client_by_id data.client_id)]
    (when (client:supports_method :textDocument/completion)
      (vim.lsp.completion.enable true client.id buf {:autotrigger true
                                                       :cmp better-match?}))
    nil))

(fn setup []
  (set vim.o.autocomplete true)
  (set vim.opt.complete
       [lsp-source snippet-source (unpack buffer-sources)])
  (set vim.opt.completeopt [:menuone :noselect :popup :fuzzy])
  (set vim.opt.wildmode ["noselect:lastused" :full])
  (set vim.opt.wildoptions [:pum :fuzzy])

  (vim.keymap.set :i "<C-y>" accept {:expr true :desc "Accept completion"})
  (vim.keymap.set :i "<C-f>" (scroll-docs "<C-f>" "<C-e>")
                  {:desc "Scroll documentation down"})
  (vim.keymap.set :i "<C-b>" (scroll-docs "<C-b>" "<C-y>")
                  {:desc "Scroll documentation up"})

  (let [group (vim.api.nvim_create_augroup :config.completion {:clear true})]
    (vim.api.nvim_create_autocmd :LspAttach {:callback enable-lsp : group})
    (vim.api.nvim_create_autocmd :CmdlineChanged
                                 {:pattern [":" "/" "?"]
                                  :callback (fn [_]
                                              (vim.fn.wildtrigger)
                                              nil)
                                  : group})))

{: complete
 : setup
 : skip-buffer-words}

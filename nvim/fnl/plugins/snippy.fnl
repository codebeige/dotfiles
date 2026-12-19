(fn jump [direction snippy? plug key]
  (fn []
    (if (vim.snippet.active {: direction})
        (string.format "<Cmd>lua vim.snippet.jump(%d)<CR>" direction)
        (snippy?)
        plug
        key)))

(fn expand-completed [_]
  (when (and (= :accept vim.v.event.reason)
             (vim.tbl_get vim.v.completed_item :user_data :snippy))
    (let [snippy (require :snippy)]
      (snippy.complete_done)))
  nil)

(fn word-start []
  (let [before (string.sub (vim.fn.getline ".") 1 (- (vim.fn.col ".") 1))
        start (vim.fn.match before "\\k*$")]
    (if (or (= start (length before))
            (string.find (string.sub before start start) "[.:/]"))
        -2
        start)))

(fn line-start? []
  (let [before (string.sub (vim.fn.getline ".") 1 (- (vim.fn.col ".") 1))]
    (not= nil (string.find before "^%s*%S*$"))))

(fn offer? [item base]
  (let [{: option} item.user_data.snippy.snippet]
    (and (vim.startswith item.word base)
         (or (not option.beginning) (line-start?)))))

(fn complete [find-start base]
  (if (= 1 find-start)
      (word-start)
      (let [snippy (require :snippy)]
        (icollect [_ item (ipairs (snippy.get_completion_items))]
          (when (offer? item base) item)))))

(fn config []
  (let [snippy (require :snippy)
        group (vim.api.nvim_create_augroup :plugins.snippy {:clear true})]
    (snippy.setup {:mappings {:x {:<C-j> :cut_text}}})
    (vim.keymap.set [:i :s] "<C-j>"
                    (jump 1
                          snippy.can_expand_or_advance
                          "<Plug>(snippy-expand-or-advance)"
                          "<C-j>")
                    {:expr true :remap true :desc "Next snippet field"})
    (vim.keymap.set [:i :s] "<C-k>"
                    (jump -1
                          #(snippy.can_jump -1)
                          "<Plug>(snippy-previous)"
                          "<C-k>")
                    {:expr true :remap true :desc "Previous snippet field"})
    (vim.api.nvim_create_autocmd :CompleteDone {:callback expand-completed
                                                : group})))

{: complete
 : config}

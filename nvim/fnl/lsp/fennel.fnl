(local completion (require :config.completion))

(local name :fennel-ls)

(fn on-attach [_ buffer]
  (completion.skip-buffer-words buffer))

(local config
  {:cmd ["fennel-ls"]
   :filetypes [:fennel]
   :root_markers ["flsproject.fnl" ".git"]
   :on_attach on-attach})

{: name
 : config}

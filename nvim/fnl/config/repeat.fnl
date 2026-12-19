(var last-mapping nil)

(fn dot? [lhs]
  (or (lhs:match "^%d*%.$") (lhs:match "^\".%d*%.$")))

(fn typed-ex? [{: type : lhs}]
  (and (= type :excmd) (vim.startswith lhs ":")))

(fn mapping? [{: type}]
  (or (= type :excmd) (= type :mapping)))

(fn visual-ex? [{: type : keys}]
  (and (= type :visual)
       keys
       (or (keys:find ":" 1 true)
           (keys:find (vim.keycode "<Cmd>") 1 true))))

(fn normal-mapping? [{: lhs}]
  (not= "" (vim.fn.maparg (vim.fn.keytrans lhs) :n)))

(fn new-change? [buf {: changed : undoseq}]
  (when (and changed (vim.api.nvim_buf_is_valid buf))
    (let [vars (. vim.b buf)
          seen (or vars.repeat_undoseq 0)
          seq (or undoseq 0)]
      (set vars.repeat_undoseq (math.max seen seq))
      (< seen seq))))

(fn track [{: buf : data}]
  (when (and (new-change? buf data)
             (not (dot? data.lhs))
             (not (typed-ex? data)))
    (if (visual-ex? data) (set last-mapping data)
        (not (mapping? data)) (set last-mapping nil)
        (or data.keys (normal-mapping? data)) (set last-mapping data)))
  nil)

(fn count-prefix [{:count ?count}]
  (if (and ?count (= vim.v.count 0))
      ?count
      ""))

(fn repeat-mapping [{: type : lhs : keys &as data}]
  (when (< 0 vim.v.count)
    (set data.count vim.v.count))
  (if (= type :visual)
      (do (vim.api.nvim_feedkeys keys :ni false) "")
      (.. (count-prefix data) lhs)))

(fn repeat-keys []
  (vim.wait 0)
  (if last-mapping (repeat-mapping last-mapping) "."))

(fn setup []
  (let [group (vim.api.nvim_create_augroup :config.repeat {:clear true})]
    (vim.api.nvim_create_autocmd :CmdAtom {:callback track : group}))
  (vim.keymap.set :n "." repeat-keys {:expr true
                                      :remap true
                                      :replace_keycodes false
                                      :desc "Repeat last change"}))

{: setup}

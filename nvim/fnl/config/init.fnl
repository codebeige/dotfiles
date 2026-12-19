(local clojure (require :config.clojure))
(local diagnostic (require :config.diagnostic))
(local dir (require :config.dir))
(local fennel (require :config.fennel))
(local golang (require :config.golang))
(local highlight (require :config.highlight))
(local lsp (require :lsp))
(local pager (require :config.pager))
(local repeat (require :config.repeat))
(local terminal (require :config.terminal))

(fn setup []
  (clojure.setup)
  (diagnostic.setup)
  (dir.setup)
  (fennel.setup)
  (golang.setup)
  (highlight.setup)
  (lsp.setup)
  (pager.setup)
  (repeat.setup)
  (terminal.setup))

{: setup}

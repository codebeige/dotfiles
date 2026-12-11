(local blocks
  {:alt! 0
   :alt!! 0
   :are 2
   :binding 1
   :case 1
   :catch 2
   :comment 0
   :cond 0
   :condp 2
   :cond-> 1
   :cond->> 1
   :defprotocol 1
   :defrecord 2
   :defstruct 1
   :deftype 2
   :delay 0
   :do 0
   :doseq 1
   :dotimes 1
   :doto 1
   :extend 1
   :extend-protocol 1
   :extend-type 1
   :finally 0
   :for 1
   :future 0
   :go 0
   :go-loop 1
   :if 1
   :if-let 1
   :if-not 1
   :if-some 1
   :let 1
   :letfn 1
   :locking 1
   :loop 1
   :match 1
   :ns 1
   :proxy 2
   :struct-map 1
   :testing 1
   :thread 0
   :try 0
   :when 1
   :when-first 1
   :when-let 1
   :when-not 1
   :when-some 1
   :while 1
   :with-local-vars 1
   :with-open 1
   :with-out-str 0
   :with-precision 1
   :with-redefs 1})

(fn before? [node row col]
  (let [(r c) (node:start)]
    (or (< r row) (and (= r row) (< c col)))))

(fn first-in-line? [node]
  (let [prev (node:prev_sibling)]
    (or (= nil prev)
        (< (pick-values 1 (prev:end_)) (pick-values 1 (node:start))))))

(fn display-col [buf node]
  (let [(row col) (node:start)
        [line] (vim.api.nvim_buf_get_lines buf row (+ row 1) true)]
    (vim.fn.strdisplaywidth (line:sub 1 col))))

(fn enclosing [root row col]
  (var node (root:descendant_for_range row col row col))
  (while (and node (not (before? node row col)))
    (set node (node:parent)))
  node)

(fn head-name [buf list]
  (case (list:field :value)
    [head] (when (= (head:type) :sym_lit)
             (case (head:field :name)
               [name] (vim.treesitter.get_node_text name buf)))))

(fn block-indent [buf list row col n]
  (let [elems (icollect [_ v (ipairs (list:field :value))]
                (when (before? v row col) v))
        index (length elems)
        nth (. elems (+ n 2))
        paren (display-col buf list)]
    (if (and (or (= nil nth) (first-in-line? nth)) (> index n))
      (+ paren 2)
      (> index 1)
      (display-col buf (. elems 2))
      (+ paren 1))))

(fn compute [buf row col]
  (let [parser (vim.treesitter.get_parser buf :clojure {:error false})
        tree (when parser (. (parser:parse) 1))
        list (when tree (enclosing (tree:root) row col))]
    (when (and list (= (list:type) :list_lit))
      (case (. blocks (head-name buf list))
        n (block-indent buf list row col n)))))

(fn indent []
  (let [lnum vim.v.lnum
        line (vim.fn.getline lnum)
        col (- (or (line:find "%S") 1) 1)]
    (case (pcall compute (vim.api.nvim_get_current_buf) (- lnum 1) col)
      (true n) n
      _ (vim.fn.GetClojureIndent))))

{: indent}

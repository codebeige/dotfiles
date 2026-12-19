(local string-types {:docstring true :str_lit true :string true})

(fn enclosing-string [row]
  (case (vim.treesitter.get_parser 0 nil {:error false})
    parser (let [col (vim.fn.indent (+ row 1))]
             (parser:parse)
             (var node (vim.treesitter.get_node {:pos [row col]}))
             (while (and node (not (. string-types (node:type))))
               (set node (node:parent)))
             node)))

(fn only-string? [first-row last-row]
  (case (enclosing-string first-row)
    node (let [(end-row end-col) (node:end_)
               line (vim.fn.getline (+ end-row 1))]
           (or (< last-row end-row)
               (and (= last-row end-row)
                    (not= nil (line:find "^[%s%)%]}]*$" (+ end-col 1))))))))

(fn only-comments? [first-row last-row]
  (accumulate [comments? true
               _ line (ipairs (vim.api.nvim_buf_get_lines
                                0 first-row (+ last-row 1) false))
               &until (not comments?)]
    (not= nil (line:find "^%s*;"))))

(fn inserting? []
  (vim.list_contains [:i :R] (vim.fn.mode)))

(fn lisp-formatexpr [format-code]
  (fn []
    (let [first-row (- vim.v.lnum 1)
          last-row (+ first-row (- vim.v.count 1))]
      (if (or (inserting?)
              (only-string? first-row last-row)
              (only-comments? first-row last-row))
          1
          (format-code)))))

(fn continues-string? [row]
  (case (enclosing-string row)
    node (< (node:start) row)))

(fn reindent []
  (let [first-row (- vim.v.lnum 1)
        last-row (+ first-row (- vim.v.count 1))
        rows (fcollect [row first-row last-row]
               (when (not (continues-string? row)) row))]
    (each [_ row (ipairs rows)]
      (vim.cmd (string.format "silent keepjumps normal! %dG==" (+ row 1))))
    0))

{: lisp-formatexpr
 : reindent}

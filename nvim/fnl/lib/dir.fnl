(local dir (require :nvim.dir))

(fn listing? [buf]
  (= :table (type (. vim.b (or buf 0) :nvim_dir))))

(fn current-dir []
  (vim.api.nvim_buf_get_name 0))

(fn line->name [line]
  (let [name (if (vim.endswith line "/") (line:sub 1 -2) line)]
    (when (not= name "")
      (pick-values 1 (name:gsub "%z" "\n")))))

(fn name->line [name directory?]
  (.. (pick-values 1 (name:gsub "\n" "\000")) (if directory? "/" "")))

(fn entries [first last]
  (let [cwd (current-dir)]
    (icollect [_ line (ipairs (vim.api.nvim_buf_get_lines 0 (- first 1) last
                                                          true))]
      (case (line->name line)
        name (vim.fs.joinpath cwd name)))))

(fn selected-lines []
  (if (vim.list_contains [:v :V "\022"] (vim.fn.mode))
    (let [a (vim.fn.line :v)
          b (vim.fn.line ".")]
      (vim.api.nvim_feedkeys (vim.keycode "<Esc>") :nx false)
      (values (math.min a b) (math.max a b)))
    (let [a (vim.fn.line ".")]
      (values a (math.min (vim.fn.line "$") (+ a vim.v.count1 -1))))))

(fn selected-entries []
  (entries (selected-lines)))

(fn select [name directory?]
  (let [line (name->line name directory?)
        pattern (.. "\\C\\m^\\V" (vim.fn.escape line "\\") "\\m$")]
    (vim.fn.search pattern :cw)))

(fn reload [?name ?directory?]
  (dir._reload)
  (when ?name (select ?name ?directory?)))

(fn edit [path]
  (vim.api.nvim_cmd {:cmd :edit
                     :args [path]
                     :mods {:keepalt (listing?)}
                     :magic {:file false :bar false}}
                    {}))

(fn prompt [label ?default]
  (case (vim.fn.input {:prompt label
                       :default (or ?default "")
                       :completion :file
                       :cancelreturn ""})
    "" nil
    input (vim.fs.normalize input)))

(fn resolve [name]
  (vim.fs.abspath (vim.fs.joinpath (current-dir) name)))

(fn first-segment [name]
  (or (name:match "^([^/]+)/") name))

(fn fail [msg]
  (vim.notify msg vim.log.levels.ERROR))

(fn exists? [path]
  (not= nil (vim.uv.fs_lstat path)))

(fn toggle-hidden []
  (set vim.g.dir_hide_dotfiles (not vim.g.dir_hide_dotfiles))
  (let [entry (line->name (vim.api.nvim_get_current_line))
        line (vim.api.nvim_get_current_line)]
    (reload entry (vim.endswith line "/"))))

(fn dot-relative [path]
  (let [rel (vim.fn.fnamemodify path ":.")]
    (if (= rel path) path (.. "./" rel))))

(fn cmdline-with-entries [?cmd]
  (let [paths (icollect [_ path (ipairs (selected-entries))]
                (vim.fn.fnameescape (dot-relative path)))]
    (vim.api.nvim_feedkeys (.. ": " (table.concat paths " ")
                               (vim.keycode "<Home>")
                               (or ?cmd ""))
                           :n false)))

(fn shell-with-entries []
  (cmdline-with-entries "!"))

(fn entry-under-cursor []
  (let [line (vim.fn.line ".")]
    (case (entries line line)
      [path] (dot-relative path)
      _ (vim.keycode "<C-r><C-f>"))))

(fn yank [paths]
  (vim.fn.setreg vim.v.register (.. (table.concat paths "\n") "\n")))

(fn relative [path]
  (or (vim.fs.relpath (vim.fn.getcwd 0) path) path))

(fn yank-relative []
  (yank (icollect [_ path (ipairs (selected-entries))]
          (relative path))))

(fn yank-absolute []
  (yank (selected-entries)))

(fn home []
  (edit (vim.fs.normalize "~")))

(fn new-file []
  (case (prompt "New file: ")
    name (edit (resolve name))))

(fn new-directory []
  (case (prompt "New directory: ")
    name (let [path (resolve name)]
           (if (exists? path)
             (fail (.. "Already exists: " path))
             (let [(ok err) (pcall vim.fn.mkdir path :p)]
               (if ok
                 (reload (first-segment name) true)
                 (fail err)))))))

(fn delete-entries []
  (let [paths (selected-entries)
        msg (if (= 1 (length paths))
              (.. "Delete " (. paths 1) "?")
              (.. "Delete " (length paths) " entries?"))]
    (when (and (< 0 (length paths))
               (= 1 (vim.fn.confirm msg "&Yes\n&No" 2)))
      (each [_ path (ipairs paths)]
        (let [(ok err) (pcall vim.fs.rm path {:recursive true})]
          (when (not ok) (fail err))))
      (reload))))

(fn rename-entry []
  (case (line->name (vim.api.nvim_get_current_line))
    old (case (prompt "Rename to: " old)
          new (let [from (resolve old)
                    to (resolve new)]
                (if (exists? to)
                  (fail (.. "Already exists: " to))
                  (let [(ok err) (vim.uv.fs_rename from to)]
                    (if ok
                      (reload (first-segment new)
                              (or (not= new (first-segment new))
                                  (= 1 (vim.fn.isdirectory to))))
                      (fail err))))))))

(local suffix-ns (vim.api.nvim_create_namespace :lib.dir.suffixes))

(fn suffix? [line]
  (and (not (vim.endswith line "/"))
       (accumulate [found false _ suffix (ipairs (vim.opt.suffixes:get))
                    &until found]
         (and (not= suffix "") (vim.endswith line suffix)))))

(fn rank [line]
  (if (vim.endswith line "/") 1 (suffix? line) 3 2))

(fn shape-listing [{: buf}]
  (let [hide? vim.g.dir_hide_dotfiles
        ranked (icollect [i line (ipairs (vim.api.nvim_buf_get_lines buf 0 -1
                                                                     true))]
                 (when (not (and hide? (vim.startswith line ".")))
                   {: line : i :rank (rank line)}))]
    (table.sort ranked #(if (= $1.rank $2.rank)
                          (< $1.i $2.i)
                          (< $1.rank $2.rank)))
    (vim.api.nvim_buf_set_lines buf 0 -1 true
                                (icollect [_ {: line} (ipairs ranked)] line))
    (vim.api.nvim_buf_clear_namespace buf suffix-ns 0 -1)
    (each [row {: line : rank} (ipairs ranked)]
      (when (= 3 rank)
        (vim.api.nvim_buf_set_extmark buf suffix-ns (- row 1) 0
                                      {:end_col (length line)
                                       :hl_group :SpecialKey}))))
  nil)

(fn unlist [{: buf}]
  (when (and (listing? buf) (. vim.bo buf :buflisted))
    (tset vim.bo buf :buflisted false))
  nil)

(fn reveal-dotfile []
  (when (and (not (listing?))
             (vim.startswith (vim.fn.expand "%:t") "."))
    (set vim.g.dir_hide_dotfiles false)))

(fn up []
  (reveal-dotfile)
  "<Plug>(nvim-dir-up)")

(fn up-in [cmd]
  (fn []
    (let [count (if (< 0 vim.v.count) (tostring vim.v.count) "")]
      (reveal-dotfile)
      (vim.cmd cmd)
      (vim.api.nvim_feedkeys (.. count (vim.keycode "<Plug>(nvim-dir-up)"))
                             :m false))))

(fn navbar-width []
  (or vim.g.dir_navbar_width 30))

(fn navbar? [win]
  (= true (. vim.w win :dir_navbar)))

(fn find-navbar []
  (accumulate [found nil _ win (ipairs (vim.api.nvim_tabpage_list_wins 0))
               &until found]
    (when (navbar? win) win)))

(fn main-window [navbar]
  (let [prev (vim.fn.win_getid (vim.fn.winnr "#"))
        usable? #(and (not= 0 $1) (not= navbar $1)
                      (vim.api.nvim_win_is_valid $1)
                      (= "" (vim.fn.win_gettype $1)))]
    (if (usable? prev)
      prev
      (accumulate [found nil _ win (ipairs (vim.api.nvim_tabpage_list_wins 0))
                   &until found]
        (when (usable? win) win)))))

(fn reveal-target []
  (let [name (vim.api.nvim_buf_get_name 0)]
    (if (listing?)
      {:dir name}
      (and (not= name "") (= "" vim.bo.buftype) (not (name:find "://")))
      (let [path (vim.fs.abspath name)]
        {:dir (vim.fs.dirname path) :file (vim.fs.basename path)}))))

(fn close-navbar []
  (case (find-navbar)
    win (when (< 1 (length (vim.api.nvim_tabpage_list_wins 0)))
          (vim.api.nvim_win_close win false))))

(fn open-navbar []
  (let [target (reveal-target)
        existing (find-navbar)]
    (reveal-dotfile)
    (if existing
      (vim.api.nvim_set_current_win existing)
      (do (vim.cmd (.. "topleft " (navbar-width) "vsplit"))
          (set vim.w.dir_navbar true)
          (set vim.wo.winfixwidth true)
          (set vim.wo.winpinned true)))
    (case target
      {: dir : file} (do (edit dir) (select file false))
      {: dir} (edit dir)
      nil (when (not existing) (edit (vim.fn.getcwd))))
    (set vim.w.dir_navbar_listing (vim.api.nvim_get_current_buf))))

(fn move-out-of-navbar [win buf]
  (when (and (vim.api.nvim_win_is_valid win)
             (= buf (vim.api.nvim_win_get_buf win)))
    (let [listing (. vim.w win :dir_navbar_listing)
          target (main-window win)]
      (if target
        (do (vim.api.nvim_win_set_buf target buf)
            (vim.api.nvim_set_current_win target))
        (vim.api.nvim_open_win buf true {:split :right :win win}))
      (if (and listing (vim.api.nvim_buf_is_valid listing))
        (vim.api.nvim_win_set_buf win listing)
        (vim.api.nvim_win_close win false))
      (when (vim.api.nvim_win_is_valid win)
        (vim.api.nvim_win_set_width win (navbar-width))))))

(fn navbar-buffer [{: buf : file}]
  (let [win (vim.api.nvim_get_current_win)]
    (when (navbar? win)
      (if (= 1 (vim.fn.isdirectory file))
        (tset vim.w win :dir_navbar_listing buf)
        (= "" (. vim.bo buf :buftype))
        (vim.schedule #(move-out-of-navbar win buf)))))
  nil)

{: close-navbar
 : cmdline-with-entries
 : delete-entries
 : entry-under-cursor
 : home
 : navbar-buffer
 : new-directory
 : new-file
 : open-navbar
 : rename-entry
 : shape-listing
 : shell-with-entries
 : toggle-hidden
 : unlist
 : up
 : up-in
 : yank-absolute
 : yank-relative}

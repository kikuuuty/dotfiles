local function filename_column(path, width)
  local strings = require("plenary.strings")
  local name = vim.fs.basename(path)
  return strings.align_str(strings.truncate(name, width, "…", 0), width)
end

local function directory_column(path)
  local parent = path:sub(1, #path - #vim.fs.basename(path))
  return " │ " .. parent:gsub("/", "\\")
end

local function list_options(width, height)
  return {
    previewer = false,
    layout_strategy = "center",
    layout_config = { width = width, height = height, prompt_position = "bottom" },
    results_title = false,
  }
end

local function file_options(root)
  local opts = list_options(0.75, 0.60)
  -- 検索・ソートには元のパスを使い、表示だけを組み替える。
  opts.path_display = function(_, path)
    if root then
      path = vim.fs.relpath(root, path) or vim.fn.fnamemodify(path, ":~")
    end
    local file = filename_column(path, 30)
    local display = file .. directory_column(path)
    return display, { { { #file, #display }, "Comment" } }
  end
  return opts
end

local function keymap_options()
  local opts = list_options(0.75, 0.60)
  opts.show_plug = false
  local make_entry = require("telescope.make_entry").gen_from_keymaps(opts)
  local strings = require("plenary.strings")
  local key_width, category_width = 16, 14
  local columns = require("telescope.pickers.entry_display").create({
    separator = "",
    items = { {}, {}, { width = key_width }, {}, {}, {} },
  })
  local modes = {
    n = { "N", "Function" },
    i = { "I", "String" },
    x = { "V", "Keyword" },
    v = { "V", "Keyword" },
    c = { "C", "DiagnosticWarn" },
  }

  opts.entry_maker = function(mapping)
    local entry = make_entry(mapping)
    -- Enter で実行する元のキーは entry.value.lhs に残す。
    local key = entry.lhs:gsub("^<Space>", "<leader>")
    local mode = modes[entry.mode] or { entry.mode:upper(), "Normal" }
    local category, description
    if mapping.desc then
      category, description = entry.desc:match("^([%w_.-]+):%s+(.+)$")
    end
    -- 通常キーから <Plug> を呼ぶ場合は、その機能名を残す。
    description = description or entry.desc:match("^<Plug>%((.+)%)$") or entry.desc
    entry.ordinal = table.concat({ mode[1], key, description, category or "" }, " ")
    entry.display = function(_, picker)
      local text = description
      if category then
        -- 選択記号・モードと属性・区切り・カテゴリ前の空白を除いた残りを説明に使う。
        local fixed = vim.fn.strdisplaywidth(picker.selection_caret) + 3 + key_width + 3 + 2 + category_width
        local width = math.max(8, vim.api.nvim_win_get_width(picker.results_win) - fixed)
        text = strings.align_str(strings.truncate(text, width), width)
      end
      return columns({
        mode,
        { mapping.buffer ~= 0 and "@ " or "  ", "Comment" },
        { key, "Bold" },
        { " │ ", "Comment" },
        text,
        { category and "  " .. category or "", "Comment" },
      })
    end
    return entry
  end
  return opts
end

local function buffer_options(root)
  -- picker に cwd を指定するとリポジトリ外のバッファが除外されるため、表示にのみ使う。
  local make_entry = require("telescope.make_entry").gen_from_buffer({})
  local columns = require("telescope.pickers.entry_display").create({
    separator = "",
    items = { {}, {}, {}, {}, {} },
  })
  local flags = {
    ["%"] = { "●", "DiagnosticInfo" },
    ["#"] = { "○", "Comment" },
  }

  return vim.tbl_extend("force", list_options(90, 18), {
    sort_mru = true,
    sort_lastused = true,
    selection_strategy = "closest",
    entry_maker = function(item)
      local entry = make_entry(item)
      -- Windows では Git とバッファ名でパス区切りが混在することがある。
      local relative = entry.path and vim.fs.relpath(root, entry.path)
      local name = (relative or entry.filename):gsub("/", "\\")
      entry.ordinal = name
      local changed = item.info.changed == 1
      local readonly = vim.bo[item.bufnr].readonly
      entry.display = function()
        return columns({
          flags[item.flag] or " ",
          changed and { "+", "DiagnosticWarn" } or " ",
          readonly and { "=", "DiagnosticError" } or " ",
          " " .. filename_column(name, 24),
          { directory_column(name), "Comment" },
        })
      end
      return entry
    end,
  })
end

local function location_options(name, root, search)
  local makers = require("telescope.make_entry")
  local conf = require("telescope.config").values
  local opts = {}
  local make_entry
  local buffer_only = name == "current_buffer_fuzzy_find"
  local diagnostic = name == "diagnostics"
  local grep = name == "grep_string" or name == "live_grep"
  if grep then
    opts.cwd, opts.search = root, search
    if search then
      opts.additional_args = { "--word-regexp" }
      opts.__inverted = search == ""
    end
    make_entry = makers.gen_from_vimgrep(opts)
  elseif buffer_only then
    opts.results_ts_highlight = false
    make_entry = makers.gen_from_buffer_lines(opts)
  elseif diagnostic then
    make_entry = makers.gen_from_diagnostics(opts)
  else
    make_entry = makers.gen_from_quickfix(opts)
  end

  local function display(entry)
    local path = entry.filename ~= "" and entry.filename or "[No Name]"
    local file = buffer_only and "" or filename_column(path, 24) .. " "
    if diagnostic then
      file = entry.type:sub(1, 1) .. " " .. file
    end
    local prefix = file .. string.format("%5d │ ", entry.lnum)
    local text = entry.text
    local code = text:gsub("^%s+", "")
    local highlights = { { { #file, #prefix }, "Comment" } }
    if diagnostic then
      local severity = entry.type:sub(1, 1) .. entry.type:sub(2):lower()
      table.insert(highlights, { { 0, 1 }, "Diagnostic" .. severity })
    end

    -- 元のバイト列位置から、表示時に除去したインデント分を引く。
    local item = entry.value
    local length = search and #search
    if type(item) == "table" and item.end_lnum == entry.lnum and item.end_col then
      length = item.end_col - entry.col
    end
    if length and entry.col then
      local start = #prefix + entry.col - 1 - (#text - #code)
      local first, last = math.max(#prefix, start), start + length
      if first < last then
        table.insert(highlights, { { first, last }, "TelescopeMatching" })
      end
    end
    return prefix .. code, highlights
  end

  -- 表示だけを変え、ジャンプや quickfix には元のパス・行・列を渡す。
  opts.entry_maker = function(line)
    local entry = make_entry(line)
    if not entry then return end
    entry.display = display
    return entry
  end
  opts.previewer = (grep or buffer_only) and conf.grep_previewer(opts) or conf.qflist_previewer(opts)
  opts.previewer.title = function(_, entry)
    if not entry then return "Preview" end
    local path = entry.filename
    if path == "" then return "[No Name]" end
    if grep then return path end
    return (vim.fs.relpath(root, path) or vim.fn.fnamemodify(path, ":~")):gsub("/", "\\")
  end
  return opts
end

-- fromRanges は常に呼び出し元の位置。呼び出し先には to.selectionRange を使い、
-- 一覧のコード、プレビュー、ジャンプ先を同じファイルの同じ位置に揃える。
local function call_hierarchy(opts, outgoing)
  local buf = vim.api.nvim_get_current_buf()
  local win = vim.api.nvim_get_current_win()
  local method = outgoing and "callHierarchy/outgoingCalls" or "callHierarchy/incomingCalls"
  local function show(client, calls)
    local locations, names = {}, {}
    for _, call in ipairs(calls or {}) do
      local item = outgoing and call.to or call.from
      local ranges = outgoing and { item.selectionRange } or call.fromRanges
      for _, range in ipairs(ranges) do
        local location = { uri = item.uri, range = range }
        table.insert(locations, location)
        names[location] = item.name
      end
    end
    if #locations == 0 then return vim.notify("呼び出し階層の候補がありません") end
    local items = vim.lsp.util.locations_to_items(locations, client.offset_encoding)
    for _, item in ipairs(items) do
      if not item.text:find("%S") then item.text = names[item.user_data] or "" end
    end
    require("telescope.pickers").new(opts, {
      prompt_title = outgoing and "LSP Outgoing Calls" or "LSP Incoming Calls",
      finder = require("telescope.finders").new_table({ results = items, entry_maker = opts.entry_maker }),
      sorter = require("telescope.config").values.generic_sorter(opts),
      push_cursor_on_edit = true,
      push_tagstack_on_edit = true,
    }):find()
  end

  vim.lsp.buf_request_all(buf, "textDocument/prepareCallHierarchy", function(client)
    return vim.lsp.util.make_position_params(win, client.offset_encoding)
  end, function(results)
    local choices = {}
    for id, result in pairs(results) do
      for _, item in ipairs(result.result or {}) do
        table.insert(choices, { client = vim.lsp.get_client_by_id(id), item = item })
      end
    end
    local function request(choice)
      if not choice or not choice.client then return end
      choice.client:request(method, { item = choice.item }, function(err, calls)
        if err then return vim.notify(err.message, vim.log.levels.WARN) end
        show(choice.client, calls)
      end, buf)
    end
    if #choices == 0 then return vim.notify("呼び出し階層を取得できません") end
    if #choices == 1 then return request(choices[1]) end
    vim.ui.select(choices, {
      prompt = "呼び出し階層の対象",
      format_item = function(choice) return choice.item.detail or choice.item.name end,
    }, request)
  end)
end

local function set_keymaps()
  local keymap = vim.keymap.set

  -- git リポジトリのルートディレクトリを取得する
  local function get_root()
    local git_root = vim.fn.systemlist({ "git", "rev-parse", "--show-toplevel" })[1]
    if vim.v.shell_error == 0 then
      return git_root
    end
    return vim.loop.cwd()
  end

  local function location_picker(name)
    return function()
      local opts = location_options(name, get_root())
      if name == "lsp_incoming_calls" or name == "lsp_outgoing_calls" then
        return call_hierarchy(opts, name == "lsp_outgoing_calls")
      end
      require("telescope.builtin")[name](opts)
    end
  end

  local function grep_word(search)
    require('telescope.builtin').grep_string(location_options("grep_string", get_root(), search))
  end

  local function grep_yank_text()
    local text = vim.fn.getreg('"'):gsub('\r\n', '\n'):gsub('\n+$', '')
    if text ~= '' then
      grep_word(text)
    end
  end

  local function grep_clipboard_text()
    local text = vim.fn.getreg('+'):gsub('\r\n', '\n'):gsub('\n+$', '')
    if text ~= '' then
      grep_word(text)
    end
  end

  keymap("n", "<C-p>", function()
    if not vim.fs.root(vim.fn.getcwd(), ".git") then
      vim.notify("現在の作業ディレクトリは Git 管理外です")
      return
    end
    require("telescope.builtin").git_files(file_options())
  end, { desc = "Telescope: Git管理ファイルを検索" })
  keymap("n", "<leader>b", function()
    require("telescope.builtin").buffers(buffer_options(get_root()))
  end, { desc = "Telescope: バッファ一覧を表示" })
  keymap("n", "<leader>o", function()
    -- cwd を指定すると別のリポジトリの履歴が消えるため、ルートは表示にのみ使う。
    local opts = file_options(get_root())
    opts.prompt_title = "Recent Files"
    require("telescope.builtin").oldfiles(opts)
  end, { desc = "Telescope: 最近開いたファイルを検索" })
  keymap("n", "<leader>f", location_picker("live_grep"), { desc = "Telescope: リポジトリ内をgrep検索" })
  keymap("n", "<leader>g", function() grep_word(vim.fn.expand("<cword>")) end, { desc = "Telescope: カーソル下の単語をgrep検索" })
  keymap("n", "<leader>gy", grep_yank_text, { desc = "Telescope: yank内容をgrep検索" })
  keymap("n", "<leader>g*", grep_clipboard_text, { desc = "Telescope: クリップボード内容をgrep検索" })
  keymap("n", "<leader>/", location_picker("current_buffer_fuzzy_find"), { desc = "Telescope: 現在バッファ内を検索" })
  keymap("n", "<leader>gd", location_picker("lsp_definitions"), { desc = "Telescope: 定義へ移動（関数の中身を読む）" })
  keymap("n", "<leader>gr", location_picker("lsp_references"), { desc = "Telescope: 参照一覧（使用箇所を調べる）" })
  keymap("n", "<leader>gt", location_picker("lsp_type_definitions"), { desc = "Telescope: 型定義へ移動（変数の型を調べる）" })
  keymap("n", "<leader>gi", location_picker("lsp_implementations"), { desc = "Telescope: 実装へ移動（オーバーライド先を調べる）" })
  keymap("n", "<leader>gI", location_picker("lsp_incoming_calls"), { desc = "Telescope: 呼び出し元一覧（この関数をどこから呼ぶか）" })
  keymap("n", "<leader>go", location_picker("lsp_outgoing_calls"), { desc = "Telescope: 呼び出し先一覧（この関数が何を呼ぶか）" })
  keymap("n", "<leader>q", location_picker("diagnostics"), { desc = "Telescope: 診断一覧を表示" })
  keymap("n", "<leader>h", function()
    require("telescope.builtin").help_tags()
  end, { desc = "Telescope: ヘルプを検索" })
  keymap("n", "<leader>k", function()
    require("telescope.builtin").keymaps(keymap_options())
  end, { desc = "Telescope: キーマップ一覧を表示" })
end

local function selection_status(picker)
  -- Telescope は候補の移動だけでは表示を更新しないため、各 picker に一度だけ追加する。
  if not rawget(picker, "set_selection") then
    local set_selection = picker.set_selection
    function picker:set_selection(row)
      set_selection(self, row)
      self:get_status_updater(self.prompt_win, self.prompt_bufnr)()
    end
  end

  local count = picker.manager and picker.manager:num_results() or 0
  local index = picker:get_index(picker:get_selection_row())
  local text = string.format("%d / %d", math.min(index, count), count)
  -- 長い検索文字列にカウンターが重ならないようにする。
  local prompt = vim.api.nvim_buf_get_lines(picker.prompt_bufnr, 0, 1, false)[1] or ""
  if vim.fn.strdisplaywidth(prompt) + #text >= vim.api.nvim_win_get_width(picker.prompt_win) then
    return ""
  end
  return text
end

-- 標準の results_scrolling_* は Normal モードでスクロール量が v:count として再適用される。
local function scroll_results(direction, unit)
  return function(prompt_bufnr)
    local picker = require("telescope.actions.state").get_current_picker(prompt_bufnr)
    -- 検索件数が Telescope の表示上限を超えても、選択できる範囲内で止める。
    local count = picker.manager and math.min(picker.manager:num_results(), picker.max_results) or 0
    if count == 0 then return end

    local height = vim.api.nvim_win_get_height(picker.results_win)
    if unit == "line" and count <= height then return end
    local step = direction * (unit == "line" and 1 or math.max(1, math.floor(height / 2)))
    local first, last = picker:get_row(1), picker:get_row(count)
    local top, bottom = math.min(first, last), math.max(first, last)

    -- 末尾の余白までスクロールしないように表示範囲を制限する。
    local current = vim.fn.getwininfo(picker.results_win)[1].topline - 1
    local target = math.max(top, math.min(current + step, bottom - height + 1))
    local row = picker:get_selection_row()
    if unit == "line" then
      -- 選択が画面外に出るときだけ移動し、それ以外はプレビューも維持する。
      if target == current then return end
      local visible = math.max(target, math.min(row, target + height - 1))
      if visible ~= row then picker:set_selection(visible) end
    else
      picker:set_selection(math.max(top, math.min(row + step, bottom)))
    end
    if count > height then
      vim.api.nvim_win_call(picker.results_win, function()
        vim.fn.winrestview({ topline = target + 1 })
      end)
    end
  end
end

local scroll_mappings = {
  ["<C-d>"] = scroll_results(1, "half_page"),
  ["<C-u>"] = scroll_results(-1, "half_page"),
  ["<C-e>"] = scroll_results(1, "line"),
  ["<C-y>"] = scroll_results(-1, "line"),
  ["<PageDown>"] = "preview_scrolling_down",
  ["<PageUp>"] = "preview_scrolling_up",
}

return {
  {
    'nvim-telescope/telescope.nvim',
    cmd = "Telescope",
    init = set_keymaps,
    dependencies = { 'nvim-lua/plenary.nvim', 'nvim-telescope/telescope-fzf-native.nvim' },
    opts = {
      pickers = {
        live_grep = { initial_mode = "insert" },
        current_buffer_fuzzy_find = { initial_mode = "insert" },
      },
      defaults = {
        initial_mode = "normal",
        get_status_text = selection_status,
        mappings = {
          i = scroll_mappings,
          n = vim.tbl_extend("force", scroll_mappings, {
            ["/"] = function() vim.cmd("startinsert!") end,
            ["g<BS>"] = "nop",
            ["g<C-h>"] = "nop",
            ["<C-n>"] = "move_selection_next",
            ["<C-p>"] = "move_selection_previous",
          }),
        },
        layout_strategy = "vertical",
        layout_config = {
          vertical = {
            height = 0.90,
            preview_cutoff = 40,
            prompt_position = "bottom",
            width = 0.85,
          }
        },
        border = true,
        borderchars = { " ", " ", " ", " ", " ", " ", " ", " " },

        path_display = function(_, path)
          -- パス表示は filename.ext (path/to/parent/) 形式
          local tail = require("telescope.utils").path_tail(path)
          local parent = path:sub(1, #path - #tail)
          if parent == "" then
            return tail
          end

          local display_path = string.format("%s (%s)", tail, parent)
          local parent_start = #tail + 1
          local parent_end = #display_path
          -- 親ディレクトリパスは少しグレーアウトさせる
          return display_path, {
            { { parent_start, parent_end }, "Comment" },
          }
        end,

        sorting_strategy = "ascending",
        file_ignore_patterns = {
        },
      },
      extensions = {
        fzf = {
          fuzzy = true,
          override_generic_sorter = true,
          override_file_sorter = true,
          case_mode = "smart_case",
        },
      },
    },
    config = function(_, opts)
      --local function setup_highlights()
      --  -- とりあえず catppuccin のカラーコードでハードコーディング
      --  -- todo: colorscheme に合わせて適当に切り替わるようにしたい
      --  local text = "#cdd6f4"
      --  local blue = "#98b4fa"
      --  local mantle = "#1e1e2e"
      --  local crust = "#181825"
      --  vim.api.nvim_set_hl(0, "TelescopeNormal",       { bg = crust, fg = text })
      --  vim.api.nvim_set_hl(0, "TelescopeBorder",       { bg = crust, fg = crust })
      --  vim.api.nvim_set_hl(0, "TelescopePromptNormal", { bg = crust })
      --  vim.api.nvim_set_hl(0, "TelescopePromptBorder", { bg = crust, fg = crust })
      --  vim.api.nvim_set_hl(0, "TelescopePromptTitle",  { bg = crust, fg = blue })
      --  vim.api.nvim_set_hl(0, "TelescopeResultsNormal",{ bg = mantle })
      --  vim.api.nvim_set_hl(0, "TelescopeResultsBorder",{ bg = mantle, fg = mantle })
      --  vim.api.nvim_set_hl(0, "TelescopeResultsTitle", { bg = mantle, fg = blue })
      --  vim.api.nvim_set_hl(0, "TelescopePreviewNormal",{ bg = crust })
      --  vim.api.nvim_set_hl(0, "TelescopePreviewBorder",{ bg = crust, fg = crust })
      --  vim.api.nvim_set_hl(0, "TelescopePreviewTitle", { bg = crust, fg = blue })
      --end

      local telescope = require('telescope')
      telescope.setup(opts)
      --setup_highlights()

      -- fzf のビルドが失敗した場合も Telescope 標準の sorter を使えるようにする。
      local ok, err = pcall(telescope.load_extension, "fzf")
      if not ok then
        vim.notify("telescope-fzf-native: load_extension failed:\n" .. tostring(err), vim.log.levels.WARN)
      end
    end,
  },
  {
    "nvim-telescope/telescope-fzf-native.nvim",
    lazy = true,
    build = function()
      local plugin_dir = vim.fn.stdpath("data") .. "/lazy/telescope-fzf-native.nvim"
      local cmakelists = plugin_dir .. "/CMakeLists.txt"
      local build_dir  = plugin_dir .. "/build"
      local dll_path   = build_dir .. "/libfzf.dll"

      -- CMake 4.x系が3.5未満の互換性を切ったためfzf-nativeのCMakeLists.txtのバージョン指定をパッチする
      if vim.fn.filereadable(cmakelists) == 1 then
        -- 念のため cmake_minimum_required 行を検索する
        local lines = vim.fn.readfile(cmakelists)
        for i, line in ipairs(lines) do
          local v = line:match("^%s*cmake_minimum_required%s*%(%s*VERSION%s*([%d%.]+)")
          if v then
            local function ver_lt(a,b)
              local function split(s) local t={} for n in s:gmatch("%d+") do t[#t+1]=tonumber(n) end return t end
              local A,B=split(a),split(b)
              for k=1,math.max(#A,#B) do local x,y=A[k] or 0,B[k] or 0 if x~=y then return x<y end end
              return false
            end
            -- 3.5未満の場合のみ書き換え
            if ver_lt(v, "3.5") then
              lines[i] = "cmake_minimum_required(VERSION 3.16)"
              vim.fn.writefile(lines, cmakelists)
            end
            break
          end
        end
      end

      -- 古いキャッシュを削除
      vim.fn.delete(build_dir, "rf")

      -- CMakeの生成とビルド
      local out_cfg = vim.fn.system({
        "cmake",
        "-S", plugin_dir,
        "-B", build_dir,
        "-DCMAKE_BUILD_TYPE=Release",
      })
      if vim.v.shell_error ~= 0 then
        error("CMake configure failed: \n" .. out_cfg)
      end
      local out_build = vim.fn.system({
        "cmake",
        "--build", build_dir,
        "--config", "Release" -- Visual Studio のマルチコンフィグ用
      })
      if vim.v.shell_error ~= 0 then
        error("CMake build failed: \n" .. out_build)
      end

      -- build/Release/libfzf.dll に出力されるため、想定されるディレクトリにコピーする
      if vim.fn.filereadable(dll_path) == 0 then
        local candidates = vim.fn.glob(build_dir .. "/**/*fzf*.dll", false, true)
        for _, src in ipairs(candidates) do
          -- 期待名にリネームして配置
          vim.fn.mkdir(build_dir, "p")
          vim.fn.delete(dll_path) -- 既存を消しておく
          vim.fn.rename(src, dll_path)
          break
        end
      end
      if vim.fn.filereadable(dll_path) == 0 then
        error("libfzf.dll not found at: " .. dll_path .. "\nBuild output:\n" .. out_build)
      end
    end,
  },
}

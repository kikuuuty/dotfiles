local function set_keymaps()
  local keymap = vim.keymap.set

  -- git リポジトリのルートディレクトリを取得する
  local function get_root()
    local git_root = vim.fn.systemlist("git rev-parse --show-toplevel")[1]
    if vim.v.shell_error == 0 then
      return git_root
    end
    return vim.loop.cwd()
  end

  local function telescope_picker(name)
    return function()
      require('telescope.builtin')[name]()
    end
  end

  local function grep_word(search)
    require('telescope.builtin').grep_string({
      cwd = get_root(),
      search = search,
      additional_args = { "--word-regexp" },
    })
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

  keymap("n", "<C-p>", telescope_picker("git_files"), { desc = "Telescope: Git管理ファイルを検索" })
  keymap("n", "<leader>b", telescope_picker("buffers"), { desc = "Telescope: バッファ一覧を表示" })
  keymap("n", "<leader>o", telescope_picker("oldfiles"), { desc = "Telescope: 最近開いたファイルを検索" })
  keymap("n", "<leader>f", function()
    require('telescope.builtin').live_grep({ cwd = get_root() })
  end, { desc = "Telescope: リポジトリ内をgrep検索" })
  keymap("n", "<leader>g", function() grep_word(vim.fn.expand("<cword>")) end, { desc = "Telescope: カーソル下の単語をgrep検索" })
  keymap("n", "<leader>gy", grep_yank_text, { desc = "Telescope: yank内容をgrep検索" })
  keymap("n", "<leader>g*", grep_clipboard_text, { desc = "Telescope: クリップボード内容をgrep検索" })
  keymap("n", "<leader>/", telescope_picker("current_buffer_fuzzy_find"), { desc = "Telescope: 現在バッファ内を検索" })
  keymap("n", "<leader>gd", telescope_picker("lsp_definitions"), { desc = "Telescope: 定義へ移動" })
  keymap("n", "<leader>gr", telescope_picker("lsp_references"), { desc = "Telescope: 参照一覧を表示" })
  keymap("n", "<leader>gt", telescope_picker("lsp_type_definitions"), { desc = "Telescope: 型定義へ移動" })
  keymap("n", "<leader>gi", telescope_picker("lsp_implementations"), { desc = "Telescope: 実装へ移動" })
  keymap("n", "<leader>gI", telescope_picker("lsp_incoming_calls"), { desc = "Telescope: 呼び出し元一覧を表示" })
  keymap("n", "<leader>go", telescope_picker("lsp_outgoing_calls"), { desc = "Telescope: 呼び出し先一覧を表示" })
  keymap("n", "<leader>q", telescope_picker("diagnostics"), { desc = "Telescope: 診断一覧を表示" })
  keymap("n", "<leader>h", telescope_picker("help_tags"), { desc = "Telescope: ヘルプを検索" })
  keymap("n", "<leader>k", telescope_picker("keymaps"), { desc = "Telescope: キーマップ一覧を表示" })
end

return {
  {
    'nvim-telescope/telescope.nvim',
    cmd = "Telescope",
    init = set_keymaps,
    dependencies = { 'nvim-lua/plenary.nvim', 'nvim-telescope/telescope-fzf-native.nvim' },
    opts = {
      defaults = {
        mappings = {
          n = {
            ["<C-n>"] = "move_selection_next",
            ["<C-p>"] = "move_selection_previous",
          },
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
        --find_command = {
        --    "fd",
        --    "--type", "f",
        --    --"--hidden", -- 隠しファイル/ディレクトリも含める
        --    "--follow", -- シンボリックリンクを辿る
        --    "--strip-cwd-prefix",
        --    "--exclude", ".git",
        --},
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

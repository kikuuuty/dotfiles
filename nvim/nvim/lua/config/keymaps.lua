local keymap = vim.keymap.set

-- git リポジトリのルートディレクトリを取得する
local function get_root()
  local git_root = vim.fn.systemlist("git rev-parse --show-toplevel")[1]
  if vim.v.shell_error == 0 then
    return git_root
  end
  return vim.loop.cwd()
end

-- ウィンドウ移動（Ctrl + hjkl）
keymap('n', '<C-h>', '<C-w>h')
keymap('n', '<C-j>', '<C-w>j')
keymap('n', '<C-k>', '<C-w>k')
keymap('n', '<C-l>', '<C-w>l')

-- 検索結果を中央に
keymap('n', 'n', 'nzz')
keymap('n', 'N', 'Nzz')

-- スニペット
keymap({"i"}, "<C-K>", function() require("luasnip").expand() end, { silent = true, desc = "LuaSnip: スニペットを展開" })
keymap({"i", "s"}, "<C-l>", function() require("luasnip").jump(1) end, { silent = true, desc = "LuaSnip: 次の位置へジャンプ" })
keymap({"i", "s"}, "<C-h>", function() require("luasnip").jump(-1) end, { silent = true, desc = "LuaSnip: 前の位置へジャンプ" })
keymap({"i", "s"}, "<C-e>", function()
  local ls = require("luasnip")
  if ls.choice_active() then
    ls.change_choice(1)
  end
end, { silent = true, desc = "LuaSnip: 選択肢を切り替え" })

-- Diagnostic keymaps
local diagnostic = vim.diagnostic
keymap("n", "[d", diagnostic.goto_prev, { desc = "Diagnostic: 前の診断へ移動" })
keymap("n", "]d", diagnostic.goto_next, { desc = "Diagnostic: 次の診断へ移動" })
--keymap("n", "<leader>q", diagnostic.setqflist, { desc = "Diagnostic: 診断をQuickFixへ送る" }) -- Telescope側を利用
keymap("n", "<leader>e", diagnostic.open_float, { desc = "Diagnostic: 現在位置の診断を表示" })

-- LSP jump keymaps
local lsp_buf = vim.lsp.buf
keymap("n", "gd", lsp_buf.definition, { desc = "LSP: 定義へ移動" })
keymap("n", "gD", lsp_buf.declaration, { desc = "LSP: 宣言へ移動" })
keymap("n", "gr", lsp_buf.references, { desc = "LSP: 参照へ移動" })
keymap("n", "gt", lsp_buf.type_definition, { desc = "LSP: 型定義へ移動" })
keymap("n", "gi", lsp_buf.implementation, { desc = "LSP: 実装へ移動" })
keymap("n", "<leader>rn", lsp_buf.rename, { desc = "LSP: シンボル名を変更" })

-- Visual: 選択範囲をアルファベット順にソート
keymap("v", "<leader>s", ":sort<CR>", { silent = true, desc = "Visual: 選択範囲をソート" })

-- Telescope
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

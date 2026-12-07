local keymap = vim.keymap.set

-- ウィンドウ移動（Ctrl + hjkl）
keymap('n', '<C-h>', '<C-w>h')
keymap('n', '<C-j>', '<C-w>j')
keymap('n', '<C-k>', '<C-w>k')
keymap('n', '<C-l>', '<C-w>l')

-- 検索結果を中央に
keymap('n', 'n', 'nzz')
keymap('n', 'N', 'Nzz')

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

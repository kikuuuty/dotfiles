return {
  "neovim/nvim-lspconfig",
  lazy = true,
  init = function(plugin)
    -- FileType を再実行せず、最初の対象バッファで読み込む。
    vim.api.nvim_create_autocmd("FileType", {
      pattern = { "c", "cpp", "lua", "cs" },
      once = true,
      callback = function()
        require("lazy").load({ plugins = { plugin.name } })
      end,
    })
  end,
  dependencies = {
    {
      "mason-org/mason-lspconfig.nvim",
      dependencies = { "mason-org/mason.nvim" },
      cmd = { "LspInstall", "LspUninstall" },
      opts = {
        ensure_installed = { "lua_ls", "csharp_ls" },
        automatic_enable = false, -- 手動で有効化する
      },
    },
  },
  config = function()
    -- LSP rename のデフォルト値を消す
    local orig = vim.ui.input
    vim.ui.input = function(opts, on_confirm)
      if opts and opts.prompt == "New Name: " then
        opts.default = ""
      end
      orig(opts, on_confirm)
    end

    vim.lsp.config("clangd", {
      cmd = {
        "clangd",
        "--background-index",
        "--clang-tidy",
        "--header-insertion=iwyu",
        "--completion-style=detailed",
        "--function-arg-placeholders",
        "--fallback-style=llvm",
        "--query-driver=**/cl.exe,**/cl.EXE,**/clang*.exe,**/clang*.EXE",
      },
      root_markers = { ".clangd", "compile_commands.json" },
      filetypes = { "c", "cpp" }
    })

    vim.lsp.config("lua_ls", {
      settings = {
        Lua = {
          diagnostics = { globals = { "vim" }, },
        },
      },
    })

    vim.lsp.enable({ "clangd", "lua_ls", "csharp_ls" })
  end,
}

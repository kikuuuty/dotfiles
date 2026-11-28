local filetypes = { "c", "cpp", "cs", "lua", "python", "json" }

return {
  "nvim-treesitter/nvim-treesitter",
  branch = "main",
  lazy = false,
  build = ":TSUpdate",
  config = function()
    local get_lang = vim.treesitter.language.get_lang
    require("nvim-treesitter").install(vim.tbl_map(get_lang, filetypes))

    vim.api.nvim_create_autocmd("FileType", {
      group = vim.api.nvim_create_augroup("dotfiles_treesitter", { clear = true }),
      pattern = filetypes,
      callback = function(event)
        local lang = get_lang(event.match)
        -- 初回の非同期インストール中は、利用できるパーサーだけを使う。
        if not vim.treesitter.language.add(lang) then
          return
        end
        vim.treesitter.start(event.buf, lang)

        if vim.tbl_contains({ "lua", "python", "json" }, lang) then
          vim.bo[event.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
        end
      end,
    })
  end,
}

return {
  "L3MON4D3/LuaSnip",
  version = "v2.*",
  event = "InsertEnter",
  cmd = { "LuaSnipListAvailable", "LuaSnipUnlinkCurrent" },
  init = function()
    local keymap = vim.keymap.set

    keymap({"i"}, "<C-K>", function() require("luasnip").expand() end, { silent = true, desc = "LuaSnip: スニペットを展開" })
    keymap({"i", "s"}, "<C-l>", function() require("luasnip").jump(1) end, { silent = true, desc = "LuaSnip: 次の位置へジャンプ" })
    keymap({"i", "s"}, "<C-h>", function() require("luasnip").jump(-1) end, { silent = true, desc = "LuaSnip: 前の位置へジャンプ" })
    keymap({"i", "s"}, "<C-e>", function()
      local ls = require("luasnip")
      if ls.choice_active() then
        ls.change_choice(1)
      end
    end, { silent = true, desc = "LuaSnip: 選択肢を切り替え" })
  end,
  config = function()
    --require("luasnip.loaders.from_lua").load()
  end,
}

return {
  "L3MON4D3/LuaSnip",
  version = "v2.*",
  event = "InsertEnter",
  cmd = { "LuaSnipListAvailable", "LuaSnipUnlinkCurrent" },
  config = function()
    --require("luasnip.loaders.from_lua").load()
  end,
}

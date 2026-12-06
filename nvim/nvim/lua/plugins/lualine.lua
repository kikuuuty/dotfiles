
-- 同じディレクトリの問い合わせが進行中なら、結果を待つバッファをまとめる。
local pending = {}

local function read_git(dir, args, callback)
  local cmd = vim.list_extend({ "git", "-C", dir }, args)
  local ok = pcall(vim.system, cmd, { text = true }, vim.schedule_wrap(function(result)
    callback(result.code == 0 and vim.trim(result.stdout) or nil)
  end))
  if not ok then
    callback(nil)
  end
end

local function update_git_branch(buf)
  local name = vim.api.nvim_buf_get_name(buf)
  local dir = name == "" and vim.fs.normalize(vim.fn.getcwd(), { expand_env = false }) or vim.fs.dirname(name)
  if vim.b[buf].git_branch_dir ~= dir then
    vim.b[buf].git_branch_dir = dir
    vim.b[buf].git_branch_cached = nil
  end

  if pending[dir] then
    pending[dir][buf] = true
    return
  end
  local buffers = { [buf] = true }
  pending[dir] = buffers

  local function finish(branch)
    pending[dir] = nil
    for waiting_buf in pairs(buffers) do
      if vim.api.nvim_buf_is_valid(waiting_buf) and vim.b[waiting_buf].git_branch_dir == dir then
        vim.b[waiting_buf].git_branch_cached = branch or "untracked"
      end
    end
    require("lualine").refresh({ place = { "statusline" } })
  end

  read_git(dir, { "branch", "--show-current" }, function(branch)
    if branch == "" then
      -- detached HEAD のときだけ短縮 SHA を取得する。
      read_git(dir, { "rev-parse", "--short", "HEAD" }, function(sha)
        finish(sha and ("detached@" .. sha))
      end)
    else
      finish(branch)
    end
  end)
end

return {
  "nvim-lualine/lualine.nvim",
  event = "VeryLazy",
  dependencies = { "nvim-tree/nvim-web-devicons" },
  config = function()
    require("lualine").setup({
      options = {
        theme = "auto",
        component_separators = { left = "|", right = ""},
        section_separators = { left = "", right = ""},
      },
      sections = {
        lualine_a = { "filename", },
        lualine_b = {
          { function() return vim.b.git_branch_cached or "" end, icon = "", separator = "", },
          { "diff", separator = "", },
        },
        lualine_c = { "diagnostics", },
        lualine_x = {
          { "lsp_status", separator = "|", padding = { left = 1, right = 1 }, },
          { "encoding",   separator = "|", padding = { left = 1, right = 1 }, },
          { function()
              local ff = vim.bo.fileformat
              return ({ unix = "LF", dos = "CRLF", mac = "CR" })[ff] or ff 
            end,
            separator = "|", padding = { left = 1, right = 1 },
          },
        },
        lualine_y = {
          { "location", separator = "", },
        },
        lualine_z = {
          { "progress", separator = "", },
        },
      },
    })

    vim.api.nvim_create_autocmd({ "BufEnter", "BufFilePost", "FocusGained", "DirChanged" }, {
      group = vim.api.nvim_create_augroup("dotfiles_git_branch", { clear = true }),
      callback = function(event)
        update_git_branch(event.buf)
      end,
    })

    -- 起動時の BufEnter が済んでいるウィンドウのブランチも取得する。
    local initialized = {}
    for _, win in ipairs(vim.api.nvim_list_wins()) do
      local buf = vim.api.nvim_win_get_buf(win)
      if not initialized[buf] then
        initialized[buf] = true
        vim.api.nvim_win_call(win, function()
          update_git_branch(buf)
        end)
      end
    end
  end,
}

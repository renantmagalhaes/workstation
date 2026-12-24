-- Keep plugins in line with lazy-lock.json across machines.
--
-- lazy.nvim only installs *missing* plugins on startup; plugins already on disk
-- stay on their old commit after a `git pull` brings a new lazy-lock.json.
-- On startup this compares each installed plugin's checked-out commit with the
-- lockfile and, if any differ, runs `:Lazy restore` in the background (which
-- also re-runs build hooks such as nvim-treesitter's :TSUpdate).
--
-- Skipped in headless runs (e.g. `nvim --headless "+Lazy! restore" +qa`).
-- Disable with `vim.g.lock_sync = false`.
local M = {}

local function out_of_sync()
  local lockfile = require("lazy.core.config").options.lockfile
  local ok_read, lines = pcall(vim.fn.readfile, lockfile)
  if not ok_read then
    return {}
  end
  local ok_json, lock = pcall(vim.json.decode, table.concat(lines, "\n"))
  if not ok_json or type(lock) ~= "table" then
    return {}
  end

  local git = require("lazy.manage.git")
  local stale = {}
  for name, plugin in pairs(require("lazy.core.config").plugins) do
    local pinned = lock[name] and lock[name].commit
    if pinned and plugin._.installed and not plugin._.is_local then
      local info = git.info(plugin.dir)
      if info and info.commit and info.commit ~= pinned then
        table.insert(stale, name)
      end
    end
  end
  table.sort(stale)
  return stale
end

function M.check()
  if vim.g.lock_sync == false or #vim.api.nvim_list_uis() == 0 then
    return
  end
  local ok, stale = pcall(out_of_sync)
  if not ok or #stale == 0 then
    return
  end

  local shown = table.concat(vim.list_slice(stale, 1, 8), ", ")
  if #stale > 8 then
    shown = shown .. (", +%d more"):format(#stale - 8)
  end
  vim.notify(
    ("%d plugin(s) differ from lazy-lock.json — restoring:\n%s"):format(#stale, shown),
    vim.log.levels.INFO,
    { title = "lazy-lock sync" }
  )

  vim.api.nvim_create_autocmd("User", {
    pattern = "LazyRestore",
    once = true,
    callback = function()
      vim.notify(
        "Plugins restored to lazy-lock.json. Restart Neovim to load the new versions.",
        vim.log.levels.WARN,
        { title = "lazy-lock sync" }
      )
    end,
  })
  require("lazy").restore({ show = false })
end

function M.setup()
  vim.api.nvim_create_autocmd("User", {
    pattern = "VeryLazy",
    once = true,
    callback = function()
      vim.schedule(M.check)
    end,
  })
end

return M

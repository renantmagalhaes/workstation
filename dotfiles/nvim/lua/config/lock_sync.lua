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

  -- lazy.nvim rewrites lazy-lock.json with whatever is checked out after a
  -- restore, so a plugin whose checkout fails would silently "downgrade" the
  -- committed lockfile. Keep the pulled version and report the failures.
  local lockfile = require("lazy.core.config").options.lockfile
  local original = vim.fn.readfile(lockfile, "b")

  vim.api.nvim_create_autocmd("User", {
    pattern = "LazyRestore",
    once = true,
    callback = function()
      -- scheduled so it runs after lazy.nvim has written the lockfile
      vim.schedule(function()
        if not vim.deep_equal(vim.fn.readfile(lockfile, "b"), original) then
          vim.fn.writefile(original, lockfile, "b")
          require("lazy.manage.lock").lock = {} -- drop lazy's cached copy
          require("lazy.manage.lock")._loaded = false
        end
        local failed = out_of_sync()
        if #failed > 0 then
          vim.notify(
            ("Could not restore %d plugin(s): %s\nlazy-lock.json was left unchanged. Run :Lazy restore to see the error."):format(
              #failed,
              table.concat(failed, ", ")
            ),
            vim.log.levels.ERROR,
            { title = "lazy-lock sync" }
          )
        else
          vim.notify(
            "Plugins restored to lazy-lock.json. Restart Neovim to load the new versions.",
            vim.log.levels.WARN,
            { title = "lazy-lock sync" }
          )
        end
      end)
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

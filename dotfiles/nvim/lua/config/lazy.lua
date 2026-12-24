-- Bootstrap lazy.nvim
local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not (vim.uv or vim.loop).fs_stat(lazypath) then
  local lazyrepo = "https://github.com/folke/lazy.nvim.git"
  local out = vim.fn.system({
    "git",
    "clone",
    "--filter=blob:none",
    "--branch=stable",
    lazyrepo,
    lazypath,
  })
  if vim.v.shell_error ~= 0 then
    vim.api.nvim_echo({
      { "Failed to clone lazy.nvim:\n", "ErrorMsg" },
      { out, "WarningMsg" },
      { "\nPress any key to exit..." },
    }, true, {})
    vim.fn.getchar()
    os.exit(1)
  end
end
vim.opt.rtp:prepend(lazypath)

-- Setup lazy.nvim with pure plugins (NO LazyVim framework)
require("lazy").setup({
  spec = {
    { import = "plugins" },
  },
  defaults = {
    lazy = false,
    version = false, -- use latest stable git commits pinned or specified
  },
  install = {
    colorscheme = { "cyberdream", "default" },
  },
  -- Deterministic Lockfile: Pins all plugins to audited git commit SHAs
  lockfile = vim.fn.stdpath("config") .. "/lazy-lock.json",
  -- NO AUTOMATIC BACKGROUND UPDATES: guarantees rock-solid stability!
  checker = {
    enabled = false,
    notify = false,
  },
  change_detection = {
    notify = false,
  },
  -- No plugin here needs luarocks; disabling it silences the hererocks health error
  rocks = {
    enabled = false,
  },
  performance = {
    rtp = {
      disabled_plugins = {
        "gzip",
        "tarPlugin",
        "tohtml",
        "tutor",
        "zipPlugin",
      },
    },
  },
})

-- After a `git pull` changes lazy-lock.json, restore plugins to the pinned commits
require("config.lock_sync").setup()

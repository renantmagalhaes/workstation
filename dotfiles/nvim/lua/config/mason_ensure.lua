-- Shared on-demand Mason package installer.
-- Handles fresh installations where the Mason registry cache has not been fetched yet.
local M = {}

local refreshing = false
local queue = {}
local attempted = {}

local function run_item(registry, item)
  local pkg_name = type(item) == "string" and item or item.pkg
  local bin = type(item) == "table" and item.bin or nil
  local label = type(item) == "table" and item.label or "package"
  local on_ready = type(item) == "table" and item.on_ready or nil

  if bin and vim.fn.executable(bin) == 1 then
    if on_ready then
      on_ready()
    end
    return
  end

  if not registry.has_package(pkg_name) then
    return
  end

  local pkg = registry.get_package(pkg_name)
  if pkg:is_installed() then
    if on_ready then
      on_ready()
    end
    return
  end

  if pkg:is_installing() or attempted[pkg_name] then
    return
  end

  attempted[pkg_name] = true
  vim.notify(string.format("Auto-installing %s (%s)...", label, pkg_name), vim.log.levels.INFO)

  pkg:install():once("closed", function()
    vim.schedule(function()
      if pkg:is_installed() then
        vim.notify(string.format("✓ %s installed", pkg_name), vim.log.levels.INFO)
        if on_ready then
          on_ready()
        end
      else
        vim.notify(string.format("Failed to install %s (see :Mason)", pkg_name), vim.log.levels.ERROR)
      end
    end)
  end)
end

local function flush_queue(registry)
  local pending = queue
  queue = {}
  for _, item in ipairs(pending) do
    run_item(registry, item)
  end
end

--- Ensure one or more Mason packages are installed, refreshing the registry if empty.
---@param items (string|{ pkg: string, bin?: string, label?: string, on_ready?: fun() })[]
function M.ensure(items)
  local ok_reg, registry = pcall(require, "mason-registry")
  if not ok_reg then
    return
  end

  local remaining = {}
  for _, item in ipairs(items) do
    local bin = type(item) == "table" and item.bin or nil
    local on_ready = type(item) == "table" and item.on_ready or nil
    if bin and vim.fn.executable(bin) == 1 then
      if on_ready then
        on_ready()
      end
    else
      remaining[#remaining + 1] = item
    end
  end

  if #remaining == 0 then
    return
  end

  local ok_specs, specs = pcall(registry.get_all_package_specs)
  local needs_refresh = not ok_specs or type(specs) ~= "table" or #specs == 0

  if not needs_refresh then
    for _, item in ipairs(remaining) do
      run_item(registry, item)
    end
    return
  end

  for _, item in ipairs(remaining) do
    queue[#queue + 1] = item
  end

  if refreshing then
    return
  end

  refreshing = true
  registry.refresh(vim.schedule_wrap(function(success)
    refreshing = false
    if success then
      flush_queue(registry)
    else
      queue = {}
    end
  end))
end

return M

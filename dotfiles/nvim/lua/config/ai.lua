-- AI settings shared by lua/plugins/ai.lua, the autocomplete on/off rules, and the :AI command.
--
--   :AI           menu with everything below
--   :AI setup     paste your OpenCode Go key (hidden input); it's checked, then saved outside the repo
--   :AI status    key, models, autocomplete state and subscription usage
--   :AI model     pick the autocomplete model and the chat / inline model (saved, applied right away)
--   :AI test      send one tiny request to each model and show how long it took
--   :AI toggle    autocomplete on/off in every buffer (same as <leader>it)
--   :AI chat      open/close the chat panel
--   :AI remove    delete the saved key
local oc = require("config.opencode_go")

local M = {}

-- Defaults. `:AI model` overrides them and saves the choice to ~/.config/opencode-go/settings.json
-- (outside the repo), so it survives restarts.
M.defaults = {
  -- Ghost-text autocomplete: must be fast and able to switch thinking off.
  -- Measured with thinking off: deepseek-v4.1-flash ~1-1.4 s, deepseek-v4.1-flash-fast ~0.6 s (smaller allowance)
  completion_model = "deepseek-v4.1-flash",
  -- Chat and inline code generation (`ga` in the chat buffer switches model for that chat only)
  chat_model = "deepseek-v4.1-flash",
}
-- Offered in the chat's `ga` picker (the current chat model is always added)
M.chat_models = {
  "deepseek-v4.1-flash",
  "deepseek-v4-pro",
  "glm-5.3",
  "glm-5.4",
  "kimi-k3.1-pro",
  "minimax-m4",
  "hy4",
}

local settings_file = vim.fs.dirname(oc.key_file) .. "/settings.json"

local function load_settings()
  local ok, lines = pcall(vim.fn.readfile, settings_file)
  if not ok or #lines == 0 then
    return {}
  end
  local decoded_ok, data = pcall(vim.json.decode, table.concat(lines, "\n"))
  return decoded_ok and type(data) == "table" and data or {}
end

local saved = load_settings()
M.completion_model = saved.completion_model or M.defaults.completion_model
M.chat_model = saved.chat_model or M.defaults.chat_model

local function save_settings()
  vim.fn.mkdir(vim.fs.dirname(settings_file), "p", tonumber("700", 8))
  local data = { completion_model = M.completion_model, chat_model = M.chat_model }
  return pcall(vim.fn.writefile, { vim.json.encode(data) }, settings_file)
end

---Chat models for the `ga` picker, current one first
function M.chat_model_choices()
  local list = { M.chat_model }
  for _, m in ipairs(M.chat_models) do
    if m ~= M.chat_model then
      table.insert(list, m)
    end
  end
  return list
end

local function notify(msg, level)
  vim.notify(msg, level or vim.log.levels.INFO, { title = "AI" })
end

---------------------------------------------------------------------------
-- Autocomplete on/off rules
---------------------------------------------------------------------------

-- Buffers that must never be sent for autocomplete
local IGNORED_FT = {
  TelescopePrompt = true,
  codecompanion = true,
  codecompanion_chat_input = true,
  codecompanion_input = true,
  NvimTree = true,
  alpha = true,
  help = true,
  lazy = true,
  mason = true,
  noice = true,
  notify = true,
  trouble = true,
  ["grug-far"] = true,
  DiffviewFiles = true,
}
local SECRET_NAMES = { -- Lua patterns, matched against the file's basename
  "^%.env",
  "%.env$",
  "%.pem$",
  "%.key$",
  "%.p12$",
  "%.pfx$",
  "%.kdbx$",
  "^id_%w+$",
  "^%.netrc$",
  "^%.npmrc$",
  "^%.pypirc$",
  "^auth%.json$",
  "^api_key$",
  "credential",
  "secret",
}
local SECRET_DIRS = { "/.ssh/", "/.gnupg/", "/.aws/", "/.kube/", "/.password-store/", "/.config/opencode-go/" }

function M.is_secret_file(path)
  if path == "" then
    return false
  end
  local name = vim.fs.basename(path):lower()
  for _, pat in ipairs(SECRET_NAMES) do
    if name:find(pat) then
      return true
    end
  end
  for _, dir in ipairs(SECRET_DIRS) do
    if path:find(dir, 1, true) then
      return true
    end
  end
  return false
end

---Why autocomplete is off in a buffer, or nil when it's on
---@return string?
function M.autocomplete_blocker(buf)
  local bo = vim.bo[buf]
  if vim.g.ai_autocomplete == false then
    return "turned off (<leader>it or :AI toggle)"
  elseif not oc.api_key({ silent = true }) then
    return "no API key (:AI setup)"
  elseif bo.buftype ~= "" or not bo.modifiable or IGNORED_FT[bo.filetype] then
    return "not a file buffer"
  elseif M.is_secret_file(vim.api.nvim_buf_get_name(buf)) then
    return "looks like a secrets file"
  end
end

function M.refresh(buf)
  if vim.api.nvim_buf_is_valid(buf) and vim.api.nvim_buf_is_loaded(buf) then
    vim.b[buf].minuet_virtual_text_auto_trigger = M.autocomplete_blocker(buf) == nil
  end
end

function M.refresh_all()
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    M.refresh(buf)
  end
end

function M.toggle_autocomplete()
  vim.g.ai_autocomplete = vim.g.ai_autocomplete == false
  M.refresh_all()
  notify("Autocomplete " .. (vim.g.ai_autocomplete == false and "off" or "on"))
end

---------------------------------------------------------------------------
-- Autocomplete output cleanup
--
-- OpenCode Go has no fill-in-the-middle endpoint, so minuet asks a *chat* model to act like code
-- completion. Chat models sometimes break that format: DeepSeek writes the separator as
-- `</endCompletion>` (it then lands in the file as text), wraps code in ``` fences, or re-types lines
-- that are already in the file. The rules and filters below catch those cases.
---------------------------------------------------------------------------

-- Appended to minuet's built-in prompt rules
M.completion_guidelines = [[

9. Separate completions ONLY with the exact marker <endCompletion>. Never write </endCompletion> or any other variant.
10. Write only the text that belongs at <cursorPosition>. Never repeat lines that already appear before or after it.
11. Stop when the current statement or block is complete, at most 8 lines.]]

local MARKER_VARIANTS = "<%s*/?%s*[Ee]nd[_%- ]?[Cc]ompletion%s*/?%s*>"

-- Cut a suggestion where it starts copying 2+ consecutive lines that already exist around the cursor
local function cut_repeated_block(text, context)
  local function key(a, b)
    a, b = vim.trim(a), vim.trim(b)
    if #a >= 4 and #b >= 4 then -- ignore short lines like `end`, `}`, blank
      return a .. "\0" .. b
    end
  end
  local existing = {}
  local ctx_lines =
    vim.split((context.lines_before or "") .. "\n" .. (context.lines_after or ""), "\n", { plain = true })
  for i = 1, #ctx_lines - 1 do
    local k = key(ctx_lines[i], ctx_lines[i + 1])
    if k then
      existing[k] = true
    end
  end
  local lines = vim.split(text, "\n", { plain = true })
  for i = 1, #lines - 1 do
    local k = key(lines[i], lines[i + 1])
    if k and existing[k] then
      local kept = vim.list_slice(lines, 1, i - 1)
      while #kept > 0 and vim.trim(kept[#kept]) == "" do
        table.remove(kept)
      end
      return table.concat(kept, "\n")
    end
  end
  return text
end

---Clean one suggestion: drop ``` fence lines and stop before copied blocks
function M.clean_completion(text, context)
  local lines = vim.tbl_filter(function(l)
    return not l:match("^%s*```[%w_-]*%s*$")
  end, vim.split(text, "\n", { plain = true }))
  return cut_repeated_block(table.concat(lines, "\n"), context or {})
end

---Wrap minuet's response parsing with the cleanup above. Minuet looks these functions up on every
---request, so wrapping them here works without changing the plugin. If a minuet update renames them,
---this does nothing and minuet's own behaviour is kept.
function M.patch_minuet()
  local ok, common = pcall(require, "minuet.backends.common")
  if not ok or common._ai_cleanup then
    return
  end
  local parse, filter = common.parse_completion_items, common.filter_context_sequences_in_items
  if type(parse) ~= "function" or type(filter) ~= "function" then
    return
  end
  common._ai_cleanup = true
  common.parse_completion_items = function(raw, provider)
    if type(raw) == "string" then
      raw = raw:gsub(MARKER_VARIANTS, "<endCompletion>")
    end
    return parse(raw, provider)
  end
  common.filter_context_sequences_in_items = function(items, context)
    items = filter(items, context)
    local cleaned = {}
    for _, item in ipairs(items or {}) do
      if type(item) == "string" then
        item = M.clean_completion(item, context)
      end
      if type(item) ~= "string" or vim.trim(item) ~= "" then
        table.insert(cleaned, item)
      end
    end
    return cleaned
  end
end

---------------------------------------------------------------------------
-- :AI subcommands
---------------------------------------------------------------------------

-- "2026-11-21T15:00:00.000Z" -> "Sat 21 Nov 16:00" in local time
local function local_time(iso)
  local y, mo, d, h, mi, s = (iso or ""):match("(%d+)-(%d+)-(%d+)T(%d+):(%d+):(%d+)")
  if not y then
    return "?"
  end
  local as_local = os.time({
    year = tonumber(y),
    month = tonumber(mo),
    day = tonumber(d),
    hour = tonumber(h),
    min = tonumber(mi),
    sec = tonumber(s),
  })
  local now = os.time()
  local utc_offset = os.difftime(now, os.time(os.date("!*t", now)))
  return os.date("%a %d %b %H:%M", as_local + utc_offset)
end

local function usage_lines(usage)
  local lines = {}
  for _, m in ipairs({ { "rolling", "5-hour " }, { "weekly", "Weekly " }, { "monthly", "Monthly" } }) do
    local meter = usage[m[1]]
    if meter then
      table.insert(
        lines,
        string.format(
          "  %s %3d%% used%s, resets %s",
          m[2],
          meter.percent or 0,
          meter.status == "ok" and "" or " (" .. tostring(meter.status) .. ")",
          local_time(meter.resetsAt)
        )
      )
    end
  end
  return lines
end

local function key_problem(res)
  if res.err then
    return "Couldn't reach OpenCode: " .. res.err
  elseif res.code == 401 then
    return "OpenCode rejected the key (401). Check it in the OpenCode console."
  elseif res.code == 403 then
    return "This key isn't covered by OpenCode Go (403): " .. oc.error_message(res)
  elseif res.code ~= 200 then
    return "Unexpected answer from OpenCode (HTTP " .. res.code .. "): " .. oc.error_message(res)
  end
end

local function save_and_enable(key, usage)
  local ok, err = oc.save_key(key)
  if not ok then
    return notify("Couldn't write " .. oc.key_file .. ": " .. tostring(err), vim.log.levels.ERROR)
  end
  M.refresh_all()
  local lines = { "AI is ready. Key saved to " .. vim.fn.fnamemodify(oc.key_file, ":~") .. " (" .. oc.mask(key) .. ")" }
  if oc.key_source() == "env" then
    table.insert(lines, "Note: $OPENCODE_API_KEY is set and is used instead of the saved file.")
  end
  if usage then
    table.insert(lines, "")
    table.insert(lines, "Usage:")
    vim.list_extend(lines, usage_lines(usage))
  end
  notify(table.concat(lines, "\n"))
end

function M.setup_key()
  if oc.key_source() == "file" then
    local choice = vim.fn.confirm("A key is already saved. Replace it?", "&Replace\n&Cancel", 2)
    if choice ~= 1 then
      return
    end
  end

  -- inputsecret: typed / pasted characters show as *** and the value is not kept in history
  local ok, key = pcall(vim.fn.inputsecret, "OpenCode Go API key (input hidden, paste with Ctrl+Shift+V): ")
  key = ok and vim.trim(key or "") or ""
  if key == "" then
    return notify("Setup cancelled, nothing saved.")
  end

  notify("Checking the key with OpenCode…")
  oc.fetch_usage(key, function(res)
    local problem = key_problem(res)
    if not problem then
      return save_and_enable(key, res.json and res.json.usage)
    end
    if res.err then -- offline / network trouble: let the user decide
      local choice = vim.fn.confirm(problem .. "\nSave the key anyway?", "&Save\n&Cancel", 2)
      if choice == 1 then
        save_and_enable(key)
      end
      return
    end
    notify(problem .. "\nNothing was saved.", vim.log.levels.ERROR)
  end)
end

function M.status()
  local key = oc.api_key({ silent = true })
  local source = oc.key_source()
  local blocker = M.autocomplete_blocker(vim.api.nvim_get_current_buf())

  local lines = {
    "Key:           "
      .. (
        source == "env" and ("$OPENCODE_API_KEY (" .. oc.mask(key) .. ")")
        or source == "file" and (vim.fn.fnamemodify(oc.key_file, ":~") .. " (" .. oc.mask(key) .. ")")
        or "not set, run :AI setup"
      ),
    "Autocomplete:  " .. M.completion_model .. ", " .. (blocker and ("off here: " .. blocker) or "on"),
    "Chat / inline: " .. M.chat_model,
  }

  if not key then
    return notify(table.concat(lines, "\n"), vim.log.levels.WARN)
  end

  oc.fetch_usage(key, function(res)
    local problem = key_problem(res)
    if problem then
      table.insert(lines, "")
      table.insert(lines, problem)
      return notify(table.concat(lines, "\n"), vim.log.levels.WARN)
    end
    table.insert(lines, "")
    table.insert(lines, "Usage:")
    vim.list_extend(lines, usage_lines(res.json and res.json.usage or {}))
    notify(table.concat(lines, "\n"))
  end)
end

-- One tiny real request per model, with the same settings the plugins use
---@param only? "completion"|"chat" test just one of the two models
function M.test(only)
  local key = oc.api_key()
  if not key then
    return
  end
  local checks = {}
  if only ~= "chat" then
    table.insert(checks, {
      label = "Autocomplete",
      completion = true,
      body = { model = M.completion_model, max_tokens = 64, reasoning_effort = "none" },
    })
  end
  if only ~= "completion" then
    table.insert(checks, {
      label = "Chat / inline",
      body = { model = M.chat_model, max_tokens = 1024, reasoning_effort = "low" },
    })
  end
  notify("Testing " .. (#checks == 1 and checks[1].body.model or (#checks .. " models")) .. " (tiny request)…")
  local results, pending = {}, #checks
  for i, check in ipairs(checks) do
    local body = vim.tbl_extend("force", check.body, {
      stream = false,
      messages = { { role = "user", content = "Reply with the single word OK." } },
    })
    oc.request(key, oc.chat_url, body, function(res)
      local name = check.label .. " (" .. check.body.model .. ")"
      if res.code == 200 then
        results[i] = string.format("✓ %s: %d ms", name, res.ms)
        local msg = res.json and res.json.choices and res.json.choices[1] and res.json.choices[1].message or {}
        local thinking = msg.reasoning_content or msg.reasoning
        if check.completion and type(thinking) == "string" and thinking ~= "" then
          results[i] = results[i] .. "\n  ⚠ this model still thinks with thinking off, so suggestions will be slow"
        end
      else
        results[i] = string.format("✗ %s: %s", name, key_problem(res) or oc.error_message(res))
      end
      pending = pending - 1
      if pending == 0 then
        local failed = vim.iter(results):any(function(r)
          return r:sub(1, 3) == "✗"
        end)
        notify(table.concat(results, "\n"), failed and vim.log.levels.ERROR or vim.log.levels.INFO)
      end
    end)
  end
end

function M.remove()
  if oc.key_source() ~= "file" and not vim.uv.fs_stat(oc.key_file) then
    return notify(
      "No saved key to remove." .. (oc.key_source() == "env" and " ($OPENCODE_API_KEY is set in your shell.)" or "")
    )
  end
  if vim.fn.confirm("Delete the saved OpenCode Go key?", "&Delete\n&Cancel", 2) ~= 1 then
    return
  end
  oc.remove_key()
  M.refresh_all()
  local msg = "Saved key deleted."
  if oc.key_source() == "env" then
    msg = msg .. " $OPENCODE_API_KEY is still set, so AI keeps working until you unset it."
  end
  notify(msg)
end

---------------------------------------------------------------------------
-- Model picker
---------------------------------------------------------------------------

local TARGETS = {
  completion = "completion",
  autocomplete = "completion",
  chat = "chat",
  inline = "chat",
}

---Chat models OpenCode Go offers right now (public list, no key needed)
local function fetch_models(cb)
  vim.system(
    { "curl", "-sS", "-m", "15", "-H", "User-Agent: " .. oc.user_agent, oc.models_url },
    { text = true },
    vim.schedule_wrap(function(out)
      local ok, json = pcall(vim.json.decode, out.stdout or "")
      if out.code ~= 0 or not ok or type(json) ~= "table" or type(json.data) ~= "table" then
        return cb(nil)
      end
      cb(vim.tbl_filter(function(m)
        return m.type == "chat"
      end, json.data))
    end)
  )
end

---Switch a model, save it, apply it to the running plugins and test it
---@param target "completion"|"chat"
---@param id string model id, e.g. "deepseek-v4.1-flash"
function M.set_model(target, id)
  if target == "completion" then
    M.completion_model = id
    local minuet = package.loaded["minuet"] -- read on every request, so this applies immediately
    if minuet then
      minuet.config.provider_options.openai_compatible.model = id
    end
  else
    M.chat_model = id
    local cc_config = package.loaded["codecompanion.config"]
    if cc_config and type(cc_config.interactions.inline.adapter) == "table" then
      cc_config.interactions.inline.adapter.model = id
    end
  end
  local saved_ok = save_settings()
  notify(
    (target == "completion" and "Autocomplete" or "Chat & inline")
      .. " model: "
      .. id
      .. (target == "chat" and "\nNew chats use it; in an open chat press ga to switch." or "")
      .. (saved_ok and "" or "\n(Couldn't save the choice to " .. settings_file .. ")")
  )
  M.test(target)
end

---@param target? "completion"|"chat" nil asks which one
function M.pick_model(target)
  if not target then
    local options = {
      { target = "completion", label = "Autocomplete    now: " .. M.completion_model },
      { target = "chat", label = "Chat & inline   now: " .. M.chat_model },
    }
    return vim.ui.select(options, {
      prompt = "Which model?",
      format_item = function(o)
        return o.label
      end,
    }, function(choice)
      if choice then
        M.pick_model(choice.target)
      end
    end)
  end

  fetch_models(function(models)
    if not models then
      notify("Couldn't load the model list from OpenCode, showing the built-in list.", vim.log.levels.WARN)
      models = vim.tbl_map(function(id)
        return { id = id }
      end, vim.list_extend({ M.defaults.completion_model }, M.chat_models))
    end
    local current = target == "completion" and M.completion_model or M.chat_model
    if target == "completion" then
      -- Fast "flash" models first: autocomplete needs speed more than smarts
      local function fast(m)
        return m.id:find("flash") or m.id:find("fast")
      end
      local fast_first = vim.tbl_filter(fast, models)
      vim.list_extend(
        fast_first,
        vim.tbl_filter(function(m)
          return not fast(m)
        end, models)
      )
      models = fast_first
    end
    vim.ui.select(models, {
      prompt = (target == "completion" and "Autocomplete" or "Chat & inline") .. " model",
      format_item = function(m)
        return string.format("%s %-26s %s", m.id == current and "●" or " ", m.id, m.name or "")
      end,
    }, function(choice)
      if choice then
        M.set_model(target, choice.id)
      end
    end)
  end)
end

local commands = {
  { name = "setup", desc = "Set up / change API key", run = M.setup_key },
  { name = "status", desc = "Status & usage", run = M.status },
  {
    name = "model",
    desc = "Change autocomplete / chat model",
    run = function(args)
      local target = args[1] and TARGETS[args[1]]
      if args[1] and not target then
        return notify("Use :AI model [autocomplete|chat] [model-id]", vim.log.levels.ERROR)
      end
      if target and args[2] then
        return M.set_model(target, args[2])
      end
      M.pick_model(target)
    end,
  },
  {
    name = "test",
    desc = "Test both models",
    run = function(args)
      M.test(args[1] and TARGETS[args[1]])
    end,
  },
  { name = "toggle", desc = "Toggle autocomplete", run = M.toggle_autocomplete },
  {
    name = "chat",
    desc = "Open / close chat",
    run = function()
      vim.cmd("CodeCompanionChat Toggle")
    end,
  },
  { name = "remove", desc = "Remove saved API key", run = M.remove },
}

function M.menu()
  vim.ui.select(commands, {
    prompt = "AI (OpenCode Go)",
    format_item = function(c)
      return string.format("%-7s %s", c.name, c.desc)
    end,
  }, function(choice)
    if choice then
      choice.run({})
    end
  end)
end

local function starting_with(list, prefix)
  return vim.tbl_filter(function(n)
    return vim.startswith(n, prefix)
  end, list)
end

-- Right-click menu entries, shown only when text is selected (visual-mode menus), at the top of the menu.
-- "500.N": 500 keeps the PopUp menu where it is, N puts the entry first (built-in entries use 500).
-- Each rhs starts with ":", which Vim turns into :'<,'> so the command gets the selection.
local POPUP_ITEMS = {
  { "AI:\\ Ask\\ about\\ selection", ":CodeCompanionChat Add<CR>" },
  { "AI:\\ Explain", ":CodeCompanion /explain<CR>" },
  { "AI:\\ Fix", ":CodeCompanion /fix<CR>" },
  { "AI:\\ Edit\\ selection…", ":CodeCompanion<CR>" },
}

function M.setup_menu()
  for i, item in ipairs(POPUP_ITEMS) do
    vim.cmd(string.format("vnoremenu <silent> 500.%d PopUp.%s %s", i, item[1], item[2]))
  end
  vim.cmd(string.format("vnoremenu 500.%d PopUp.-AI- <Nop>", #POPUP_ITEMS + 1))
end

---------------------------------------------------------------------------
-- Chat context: "this script" = the file you opened the chat from
--
-- When a chat opens (new, or reopened from another file), the file you were last in is attached the
-- same way as typing #{buffer}: synced, so later edits are seen, and labelled by CodeCompanion as
-- "the main focus". It shows in the chat's Context list; delete that line to drop it.
---------------------------------------------------------------------------

local MAX_CONTEXT_BYTES = 300 * 1024
local last_file_buf -- last normal file buffer you were in
local notified = {} -- "chatbuf:buf" pairs already warned about, so a notice shows once

---Added to each message you send (not shown in the chat): tells the model which files "this script"
---means, so it works on them instead of searching the workspace. Used as CodeCompanion's
---interactions.chat.opts.prompt_decorator.
function M.decorate_prompt(content)
  local ok, codecompanion = pcall(require, "codecompanion")
  local chat = ok and codecompanion.buf_get_chat(vim.api.nvim_get_current_buf())
  if not chat then
    return content
  end
  local files = {}
  for _, item in ipairs(chat.context_items or {}) do
    if item.bufnr and item.path and item.path ~= "" then
      table.insert(files, vim.fn.fnamemodify(item.path, ":."))
    end
  end
  if #files == 0 then
    return content
  end
  return content
    .. "\n\n(Note from my editor: when I say this file, this script or this code, I mean "
    .. table.concat(files, ", ")
    .. ". Its full content is already shared above, so work on it directly; don't search or read"
    .. " other files to find it unless I ask.)"
end

local function is_file_buffer(buf)
  return vim.api.nvim_buf_is_valid(buf)
    and vim.bo[buf].buftype == ""
    and vim.api.nvim_buf_get_name(buf) ~= ""
    and not IGNORED_FT[vim.bo[buf].filetype]
end

---Attach the file you came from to a chat, unless it's already there or shouldn't be sent
local function attach_origin_file(chat_bufnr)
  local ok, codecompanion = pcall(require, "codecompanion")
  local chat = ok and codecompanion.buf_get_chat(chat_bufnr)
  local buf = last_file_buf
  if not chat or not buf or not is_file_buffer(buf) or not vim.api.nvim_buf_is_loaded(buf) then
    return
  end
  -- Explain / Fix chats already carry the selection; don't add context mid-reply.
  -- (No `modifiable` check: with the input split the chat buffer is always read-only.)
  if chat.from_prompt_library or chat._turn_in_progress then
    return
  end
  for _, item in ipairs(chat.context_items or {}) do
    if item.bufnr == buf then
      return
    end
  end
  local name = vim.fn.fnamemodify(vim.api.nvim_buf_get_name(buf), ":~:.")
  local reason
  if M.is_secret_file(vim.api.nvim_buf_get_name(buf)) then
    reason = "it looks like a secrets file."
  elseif vim.api.nvim_buf_get_offset(buf, vim.api.nvim_buf_line_count(buf)) > MAX_CONTEXT_BYTES then
    reason = "it's over 300 KB. Use #{buffer} to add it anyway."
  end
  if reason then
    local key = chat_bufnr .. ":" .. buf
    if not notified[key] then
      notified[key] = true
      notify("Not attaching " .. name .. " to the chat: " .. reason)
    end
    return
  end
  local ctx_ok, Buffer = pcall(require, "codecompanion.interactions.shared.editor_context.buffer")
  if ctx_ok then
    pcall(function()
      Buffer.new({ Chat = chat, params = "diff" }):chat_render({ bufnr = buf, params = "diff" })
    end)
  end
end

function M.setup_chat_context()
  local group = vim.api.nvim_create_augroup("AIChatContext", { clear = true })
  vim.api.nvim_create_autocmd("BufEnter", {
    group = group,
    callback = function(args)
      if is_file_buffer(args.buf) then
        last_file_buf = args.buf
      end
    end,
  })
  vim.api.nvim_create_autocmd("User", {
    group = group,
    pattern = { "CodeCompanionChatCreated", "CodeCompanionChatOpened" },
    callback = function(args)
      local chat_bufnr = args.data and args.data.bufnr
      if chat_bufnr then
        vim.schedule(function() -- after CodeCompanion has finished building the chat
          attach_origin_file(chat_bufnr)
        end)
      end
    end,
  })
end

function M.setup()
  require("config.ai_ui").setup() -- progress spinners, status bar, notifications
  M.setup_menu()
  M.setup_chat_context()
  vim.api.nvim_create_user_command("AI", function(o)
    local sub = o.fargs[1]
    if not sub then
      return M.menu()
    end
    for _, c in ipairs(commands) do
      if c.name == sub then
        return c.run(vim.list_slice(o.fargs, 2))
      end
    end
    notify("Unknown :AI command '" .. sub .. "'. Try :AI for the menu.", vim.log.levels.ERROR)
  end, {
    nargs = "*",
    desc = "AI (OpenCode Go): setup, status, model, test, toggle, chat, remove",
    complete = function(arg, line)
      local words = vim.split(vim.trim(line:sub(1, -#arg - 1)), "%s+") -- words before the one being typed
      if #words == 1 then
        return starting_with(
          vim.tbl_map(function(c)
            return c.name
          end, commands),
          arg
        )
      elseif #words == 2 and (words[2] == "model" or words[2] == "test") then
        return starting_with({ "autocomplete", "chat" }, arg)
      elseif #words == 3 and words[2] == "model" then
        return starting_with(
          vim.list.unique(vim.list_extend({ M.defaults.completion_model, "deepseek-v4.1-flash-fast" }, M.chat_models)),
          arg
        )
      end
      return {}
    end,
  })
end

return M

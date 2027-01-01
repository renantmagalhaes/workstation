-- AI feedback and chat look: what the AI is doing right now, shown where you are looking.
--
--   Chat        a spinner at the end of the reply being written ("Thinking 3s", "Reading a file 5s")
--               and a status bar between the conversation and your input box
--   Inline      a spinner on the line being edited (<leader>ii)
--   Statusline  lualine component (`M.statusline`): visible even when the chat is hidden
--   Notify      reply finished, or the agent is waiting for your approval, while the chat is out of sight
--
-- Everything here listens to CodeCompanion / minuet User events; nothing patches the plugins.
-- Used by lua/plugins/ai.lua (chat display options), lua/plugins/ui.lua (lualine) and
-- lua/plugins/markdown.lua (role header colors).
local M = {}

local approval = require("config.ai_approval")
local api = vim.api
local uv = vim.uv

local SPINNER = { "⠋", "⠙", "⠹", "⠸", "⠼", "⠴", "⠦", "⠧", "⠇", "⠏" }
local TICK_MS = 100
local NS = api.nvim_create_namespace("ai_ui_progress")

-- Role names written as chat headers ("## You" / "## AI"). render-markdown matches them to color
-- each message's header bar (lua/plugins/markdown.lua), so keep the two in step.
M.roles = { user = "You", llm = "AI" }
-- (matched against the heading node's text, which ends with the newline)
M.header_patterns = {
  user = "^## " .. M.roles.user .. "%s*$",
  llm = "^## " .. M.roles.llm .. "%s*$",
}

-- Same palette as the lualine theme (lua/plugins/ui.lua)
local C = {
  fg = "#ffffff",
  grey = "#7b8496",
  blue = "#5ea1ff",
  cyan = "#5ef1ff",
  green = "#5eff6c",
  orange = "#ffbd5e",
  red = "#ff6e5e",
  purple = "#bd5eff",
  user_bg = "#16263d",
  llm_bg = "#271a3a",
  bar_bg = "#1e2124",
}

local function set_highlights()
  local hl = function(name, val)
    api.nvim_set_hl(0, name, val)
  end
  -- Message header bars (render-markdown draws them full width with these)
  hl("AIChatUser", { fg = C.blue, bg = C.user_bg, bold = true })
  hl("AIChatUserBg", { bg = C.user_bg })
  hl("AIChatLLM", { fg = C.purple, bg = C.llm_bg, bold = true })
  hl("AIChatLLMBg", { bg = C.llm_bg })
  -- Chat winbar (title + model)
  hl("AIChatTitle", { fg = C.fg, bold = true })
  hl("AIChatModel", { fg = C.grey, italic = true })
  -- Status bar / spinners
  hl("AIStatusBusy", { fg = C.cyan, bold = true })
  hl("AIStatusWait", { fg = C.orange, bold = true })
  hl("AIStatusDone", { fg = C.green })
  hl("AIStatusStopped", { fg = C.red })
  hl("AIStatusHint", { fg = C.grey })
  hl("AIStatusKey", { fg = C.fg, bg = C.bar_bg })
  -- CodeCompanion's own groups: quieter intro text and token counts
  hl("CodeCompanionVirtualText", { fg = C.grey, italic = true })
  hl("CodeCompanionChatTokens", { fg = C.grey, italic = true })
end

---------------------------------------------------------------------------
-- State
---------------------------------------------------------------------------

---@class AIChatState
---@field phase "thinking"|"writing"|"working"|"tool"|"approval"|"question"
---@field label string
---@field started integer hrtime of the turn start
---@field changed integer hrtime of the last phase change
---@field extmark? integer

---@type table<integer, AIChatState> keyed by chat buffer
local chats = {}
---@type table<integer, { outcome: "done"|"stopped", secs: integer }> last finished turn per chat buffer
local last_turn = {}
---@type table<string, { bufnr: integer, row: integer, started: integer, extmark?: integer }> keyed by inline id
local inlines = {}
---@type table<string, integer> other CodeCompanion requests (e.g. :CodeCompanionCmd), id -> hrtime
local requests = {}
local completion = { active = 0, since = 0 } -- minuet ghost-text requests

local frame = 1
local timer ---@type uv.uv_timer_t?

local function now()
  return uv.hrtime()
end

local function elapsed_secs(since)
  return math.floor((now() - since) / 1e9)
end

local function fmt_secs(s)
  if s < 60 then
    return s .. "s"
  end
  return string.format("%dm %02ds", math.floor(s / 60), s % 60)
end

local TOOL_LABELS = {
  read_file = "Reading a file",
  grep_search = "Searching the code",
  file_search = "Finding files",
  create_file = "Creating a file",
  edit_file = "Editing a file",
  overwrite_file = "Rewriting a file",
  delete_file = "Deleting a file",
  run_command = "Running a command",
  cmd_runner = "Running a command",
  fetch_webpage = "Fetching a web page",
  web_search = "Searching the web",
  get_diagnostics = "Checking diagnostics",
  get_changed_files = "Reading git changes",
  search_help = "Reading the docs",
  memory = "Using memory",
  ask_questions = "Asking you",
}

local function tool_label(name)
  return TOOL_LABELS[name] or ("Running " .. tostring(name or "a tool"):gsub("_", " "))
end

local function busy_count()
  local n = vim.tbl_count(chats) + vim.tbl_count(inlines)
  for id, started in pairs(requests) do
    if elapsed_secs(started) > 180 then -- a request that never reported back
      requests[id] = nil
    else
      n = n + 1
    end
  end
  return n
end

local function completion_busy()
  -- minuet times out after 4 s; don't trust a counter older than that
  return completion.active > 0 and elapsed_secs(completion.since) < 6
end

---------------------------------------------------------------------------
-- Drawing
---------------------------------------------------------------------------

local function chat_obj(bufnr)
  local ok, cc = pcall(require, "codecompanion")
  return ok and cc.buf_get_chat(bufnr) or nil
end

---Chat window and input window of a chat, when visible
local function chat_windows(chat_bufnr)
  local wins = {}
  local chat = chat_obj(chat_bufnr)
  if not chat or not chat.ui then
    return wins
  end
  if chat.ui.winnr and api.nvim_win_is_valid(chat.ui.winnr) then
    table.insert(wins, chat.ui.winnr)
  end
  local input = chat.ui.input
  if input and input.winnr and api.nvim_win_is_valid(input.winnr) then
    table.insert(wins, input.winnr)
  end
  return wins
end

local function draw_chat(bufnr, state)
  if not api.nvim_buf_is_valid(bufnr) then
    chats[bufnr] = nil
    return
  end
  local wait = state.phase == "approval" or state.phase == "question"
  local icon = wait and "" or SPINNER[frame]
  local row = api.nvim_buf_line_count(bufnr) - 1
  local ok, id = pcall(api.nvim_buf_set_extmark, bufnr, NS, row, 0, {
    id = state.extmark,
    virt_text = {
      { "  " .. icon .. " " .. state.label, wait and "AIStatusWait" or "AIStatusBusy" },
      { "  " .. fmt_secs(elapsed_secs(state.started)), "AIStatusHint" },
    },
    virt_text_pos = "eol",
    hl_mode = "combine",
    priority = 200,
  })
  if ok then
    state.extmark = id
  end
end

local function clear_chat_mark(bufnr, state)
  if state.extmark and api.nvim_buf_is_valid(bufnr) then
    pcall(api.nvim_buf_del_extmark, bufnr, NS, state.extmark)
  end
end

local function draw_inline(state)
  if not api.nvim_buf_is_valid(state.bufnr) then
    return
  end
  local row = math.min(state.row, api.nvim_buf_line_count(state.bufnr) - 1)
  local ok, id = pcall(api.nvim_buf_set_extmark, state.bufnr, NS, row, 0, {
    id = state.extmark,
    virt_text = {
      { "  " .. SPINNER[frame] .. " AI is editing", "AIStatusBusy" },
      { "  " .. fmt_secs(elapsed_secs(state.started)) .. "  (q to stop)", "AIStatusHint" },
    },
    virt_text_pos = "eol",
    hl_mode = "combine",
    priority = 200,
  })
  if ok then
    state.extmark = id
  end
end

local function refresh_bars()
  -- Status bars live in winbars of the chat input windows; lualine holds the statusline
  for bufnr in pairs(chats) do
    for _, win in ipairs(chat_windows(bufnr)) do
      pcall(api.nvim__redraw, { win = win, winbar = true })
    end
  end
  if package.loaded["lualine"] then
    pcall(require("lualine").refresh, { scope = "tabpage", place = { "statusline" } })
  else
    vim.cmd.redrawstatus()
  end
end

local end_turn -- defined below

---True when CodeCompanion is no longer working on this chat although no "done" event arrived
local function turn_is_stale(bufnr, state)
  if state.phase == "approval" or state.phase == "question" or elapsed_secs(state.changed) < 3 then
    return false
  end
  local chat = chat_obj(bufnr)
  return not chat or (chat.current_request == nil and not chat._turn_in_progress)
end

local function tick()
  frame = frame % #SPINNER + 1
  for bufnr, state in pairs(chats) do
    if turn_is_stale(bufnr, state) then
      end_turn(bufnr, "done", { quiet = true })
    else
      draw_chat(bufnr, state)
    end
  end
  for _, state in pairs(inlines) do
    draw_inline(state)
  end
  refresh_bars()
  if busy_count() == 0 and not completion_busy() then
    timer:stop()
  end
end

local function ensure_timer()
  timer = timer or uv.new_timer()
  if timer and not timer:is_active() then
    timer:start(0, TICK_MS, vim.schedule_wrap(tick))
  end
end

---------------------------------------------------------------------------
-- Chat state transitions
---------------------------------------------------------------------------

local function set_phase(bufnr, phase, label)
  if not bufnr then
    return
  end
  local state = chats[bufnr]
  if not state then
    state = { started = now() }
    chats[bufnr] = state
    last_turn[bufnr] = nil
  end
  state.phase = phase
  state.label = label
  state.changed = now()
  draw_chat(bufnr, state)
  ensure_timer()
end

---Is the user looking at this chat (its chat or input window is the current window)?
local function chat_focused(bufnr)
  return vim.tbl_contains(chat_windows(bufnr), api.nvim_get_current_win())
end

local function notify(msg, level)
  vim.notify(msg, level or vim.log.levels.INFO, { title = "AI" })
end

---@param opts? { quiet?: boolean } quiet: no "reply ready" notification
function end_turn(bufnr, outcome, opts)
  local state = chats[bufnr]
  if not state then
    return
  end
  chats[bufnr] = nil
  clear_chat_mark(bufnr, state)
  local secs = elapsed_secs(state.started)
  last_turn[bufnr] = { outcome = outcome, secs = secs }
  if outcome == "done" and not (opts and opts.quiet) and not chat_focused(bufnr) then
    notify(
      string.format("Reply ready (%s).", fmt_secs(secs))
        .. (#chat_windows(bufnr) == 0 and " Press <leader>ic to open the chat." or "")
    )
  end
  refresh_bars()
end

---------------------------------------------------------------------------
-- Public: statusline / winbar pieces
---------------------------------------------------------------------------

---lualine component: spinner + what the AI is doing, empty when idle
function M.statusline()
  local _, state = next(chats)
  if state then
    local wait = state.phase == "approval" or state.phase == "question"
    return (wait and " " or SPINNER[frame] .. " ")
      .. "AI "
      .. state.label:lower()
      .. " "
      .. fmt_secs(elapsed_secs(state.started))
  end
  local _, inline = next(inlines)
  if inline then
    return SPINNER[frame] .. " AI editing " .. fmt_secs(elapsed_secs(inline.started))
  end
  if next(requests) then
    return SPINNER[frame] .. " AI working"
  end
  if completion_busy() then
    return SPINNER[frame] .. " 󰚩"
  end
  return ""
end

---lualine color for M.statusline()
function M.statusline_color()
  local _, state = next(chats)
  if state and (state.phase == "approval" or state.phase == "question") then
    return { fg = C.orange, gui = "bold" }
  end
  if not state and not next(inlines) and not next(requests) then
    return { fg = C.grey } -- autocomplete only
  end
  return { fg = C.cyan, gui = "bold" }
end

---@class AIBarSegment
---@field parts { [1]: string, [2]: string }[] text + highlight group pairs, shown or dropped together
---@field action? integer Clickable approval choice
---@field prio? integer lower is dropped first when the bar is too narrow; nil = always shown

---Build a winbar line, dropping optional segments (lowest prio first) until it fits the window
---@param width integer
---@param left AIBarSegment[]
---@param right AIBarSegment[]
local function fit_bar(width, left, right)
  local all = vim.list_extend(vim.list_extend({}, left), right)
  local used = 0
  for _, seg in ipairs(all) do
    seg.width = 0
    for _, part in ipairs(seg.parts) do
      seg.width = seg.width + vim.fn.strdisplaywidth(part[1])
    end
    used = used + seg.width
  end
  local optional = vim.tbl_filter(function(seg)
    return seg.prio ~= nil
  end, all)
  table.sort(optional, function(a, b)
    return a.prio < b.prio
  end)
  for _, seg in ipairs(optional) do
    if used <= width then
      break
    end
    seg.dropped = true
    used = used - seg.width
  end
  local function render(list)
    local out = {}
    for _, seg in ipairs(list) do
      if not seg.dropped then
        if seg.action then
          table.insert(out, "%" .. seg.action .. "@v:lua.AIApprovalClick@")
        end
        for _, part in ipairs(seg.parts) do
          table.insert(out, "%#" .. part[2] .. "#" .. part[1]:gsub("%%", "%%%%"))
        end
        if seg.action then
          table.insert(out, "%T")
        end
      end
    end
    return table.concat(out)
  end
  return render(left) .. "%=" .. render(right) .. "%*"
end
M._fit_bar = fit_bar -- for tests

local function text(str, hl, prio)
  return { parts = { { str, hl } }, prio = prio }
end

---Key hints, e.g. keys({ "q", "stop", 2 }): key + description, dropped together
local function keys(...)
  return vim.tbl_map(function(spec)
    return {
      parts = { { " " .. spec[1] .. " ", "AIStatusKey" }, { " " .. spec[2] .. "  ", "AIStatusHint" } },
      prio = spec[3],
    }
  end, { ... })
end

---Winbar of the chat input window: the AI's status, or the main keys when idle
function M.input_winbar()
  local win = vim.g.statusline_winid or api.nvim_get_current_win()
  local width = api.nvim_win_get_width(win)
  local chat = chat_obj(api.nvim_win_get_buf(win))
  local bufnr = chat and chat.bufnr
  local state = bufnr and chats[bufnr]
  local hints = approval.hints(bufnr)
  if hints then
    local actions = { text(" Alt+", "AIStatusWait") }
    local function action(label, hint, priority)
      if hints[label] then
        local segment = text(" " .. hint .. " ", "AIStatusKey", priority)
        segment.action = hints[label]
        table.insert(actions, segment)
      end
    end
    action("Accept", "Y once")
    action("Reject", "R reject")
    action("View", "V view", 3)
    action("Always accept", "A always", 2)
    action("Cancel", "X cancel", 1)
    return fit_bar(width, actions, {})
  end
  if state then
    local wait = state.phase == "approval" or state.phase == "question"
    local status = wait and (" " .. state.label) or (" " .. SPINNER[frame] .. " " .. state.label .. "…")
    return fit_bar(width, {
      text(status, wait and "AIStatusWait" or "AIStatusBusy"),
      text("  " .. fmt_secs(elapsed_secs(state.started)), "AIStatusHint", 3),
      text(wait and "  · answer in the chat above" or "  · type ahead, it's sent next", "AIStatusHint", 1),
    }, keys({ "q", "stop", 2 }))
  end
  local last = bufnr and last_turn[bufnr]
  local left = text(" 󰭹 Message", "AIStatusHint", 0)
  if last then
    left = last.outcome == "done" and text(" ✓ Replied in " .. fmt_secs(last.secs), "AIStatusDone", 5)
      or text(" ■ Stopped", "AIStatusStopped", 5)
  end
  return fit_bar(
    width,
    { left },
    keys({ "⏎", "send", 6 }, { "⇧⏎", "new line", 4 }, { "ga", "model", 2 }, { "?", "keys", 1 })
  )
end

---Winbar of the chat window: title on the left, model on the right
function M.chat_winbar(metadata)
  local esc = function(s)
    return (tostring(s or ""):gsub("%%", "%%%%"))
  end
  local adapter = metadata.adapter or {}
  local model = adapter.model or adapter.formatted_name or adapter.name or ""
  return "%#AIChatTitle# 󰭹 " .. esc(metadata.title or "New chat") .. "%*%=%#AIChatModel#" .. esc(model) .. " "
end

M.intro_message = table.concat({
  "Ask about the file you came from, or anything else.",
  "⏎ send · ⇧⏎ / Alt-⏎ new line · ga switch model · q stop a reply",
  "[[ / ]] jump between messages · gy yank last code block · ? all keys",
}, "\n")

---------------------------------------------------------------------------
-- Setup
---------------------------------------------------------------------------

local INPUT_WINBAR = "%{%v:lua.require'config.ai_ui'.input_winbar()%}"

---Put the status bar on the chat's input window (it's recreated every time the chat opens)
local function attach_input_winbar(chat_bufnr)
  local chat = chat_obj(chat_bufnr)
  local input = chat and chat.ui and chat.ui.input
  if input and input.winnr and api.nvim_win_is_valid(input.winnr) then
    vim.wo[input.winnr][0].winbar = INPUT_WINBAR
  end
end

function M.setup()
  set_highlights()
  local group = api.nvim_create_augroup("AIUserInterface", { clear = true })
  api.nvim_create_autocmd("ColorScheme", { group = group, callback = set_highlights })

  local function on(pattern, fn)
    api.nvim_create_autocmd("User", {
      group = group,
      pattern = pattern,
      callback = function(args)
        fn(args.data or {})
      end,
    })
  end

  -- A chat turn: submit -> request (thinking -> writing) -> tools -> request ... -> done
  on("CodeCompanionChatSubmitted", function(d)
    approval.follow(chat_obj(d.bufnr))
    set_phase(d.bufnr, "thinking", "Thinking")
  end)
  on("CodeCompanionRequestStarted", function(d)
    if d.interaction == "chat" and d.bufnr then
      set_phase(d.bufnr, "thinking", "Thinking")
    elseif d.interaction ~= "inline" and d.id then
      requests[tostring(d.id)] = now()
      ensure_timer()
    end
  end)
  on("CodeCompanionRequestStreaming", function(d)
    if d.interaction == "chat" and chats[d.bufnr] then
      set_phase(d.bufnr, "writing", "Writing")
    end
  end)
  on("CodeCompanionRequestFinished", function(d)
    if d.interaction == "chat" and chats[d.bufnr] then
      set_phase(d.bufnr, "working", "Working")
    elseif d.id then
      requests[tostring(d.id)] = nil
    end
  end)
  on("CodeCompanionToolStarted", function(d)
    set_phase(d.bufnr, "tool", tool_label(d.tool))
  end)
  on("CodeCompanionToolsFinished", function(d)
    if chats[d.bufnr] then
      set_phase(d.bufnr, "working", "Working")
    end
  end)
  on("CodeCompanionToolApprovalRequested", function(d)
    set_phase(d.bufnr, "approval", "Needs your approval")
    if not chat_focused(d.bufnr) then
      notify(
        "The AI is waiting for your approval" .. (d.name and (" to run " .. d.name) or "") .. ".",
        vim.log.levels.WARN
      )
    end
  end)
  on("CodeCompanionToolApprovalFinished", function(d)
    if chats[d.bufnr] then
      set_phase(d.bufnr, "working", "Working")
    end
  end)
  on("CodeCompanionToolQuestionAsked", function(d)
    set_phase(d.bufnr, "question", "Asked you a question")
    if not chat_focused(d.bufnr) then
      notify("The AI asked you a question in the chat.", vim.log.levels.WARN)
    end
  end)
  on("CodeCompanionToolQuestionAnswered", function(d)
    if chats[d.bufnr] then
      set_phase(d.bufnr, "working", "Working")
    end
  end)
  on("CodeCompanionChatDone", function(d)
    approval.clear(d.bufnr)
    end_turn(d.bufnr, "done")
  end)
  on("CodeCompanionChatStopped", function(d)
    approval.clear(d.bufnr)
    end_turn(d.bufnr, "stopped")
  end)
  on({ "CodeCompanionChatClosed", "CodeCompanionChatCleared" }, function(d)
    approval.clear(d.bufnr)
    if chats[d.bufnr] then
      clear_chat_mark(d.bufnr, chats[d.bufnr])
    end
    chats[d.bufnr], last_turn[d.bufnr] = nil, nil
  end)
  on("CodeCompanionChatOpened", function(d)
    vim.schedule(function()
      attach_input_winbar(d.bufnr)
      if approval.hints(d.bufnr) then
        approval.follow(chat_obj(d.bufnr))
      end
    end)
  end)

  -- Inline edits (<leader>ii)
  on("CodeCompanionInlineStarted", function(d)
    if not d.id or not d.bufnr then
      return
    end
    -- On the cursor line when it's inside the range being edited, else on the range's first line
    local editable = d.range and d.range.editable or {}
    local row = editable.first and (editable.first - 1) or 0
    if api.nvim_get_current_buf() == d.bufnr then
      local cursor = api.nvim_win_get_cursor(0)[1]
      if not editable.first or (cursor >= editable.first and cursor <= (editable.last or cursor)) then
        row = cursor - 1
      end
    end
    inlines[tostring(d.id)] = { bufnr = d.bufnr, row = row, started = now() }
    draw_inline(inlines[tostring(d.id)])
    ensure_timer()
  end)
  on("CodeCompanionInlineFinished", function(d)
    local state = d.id and inlines[tostring(d.id)]
    if state then
      inlines[tostring(d.id)] = nil
      if state.extmark and api.nvim_buf_is_valid(state.bufnr) then
        pcall(api.nvim_buf_del_extmark, state.bufnr, NS, state.extmark)
      end
      refresh_bars()
    end
  end)

  -- Ghost-text autocomplete (minuet)
  on("MinuetRequestStarted", function()
    if not completion_busy() then
      completion.active = 0 -- drop requests that never reported back
    end
    completion.active = completion.active + 1
    completion.since = now()
    ensure_timer()
  end)
  on("MinuetRequestFinished", function()
    completion.active = math.max(completion.active - 1, 0)
  end)
end

return M

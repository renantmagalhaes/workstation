-- CodeCompanion v20 has no renderer option for approvals. Replace only the chat
-- prompt, keeping the tool's own choices, permission checks and diff callbacks.
local M = {}
local api = vim.api
local pending = {}

function M.clear(bufnr)
  local request = pending[bufnr]
  if not request then
    return
  end
  pending[bufnr] = nil
  for _, buf in ipairs(request.buffers) do
    for _, choice in ipairs(request.choices) do
      for _, mode in ipairs({ "n", "i" }) do
        pcall(vim.keymap.del, mode, choice.keymap, { buffer = buf })
      end
    end
  end
end

function M.follow(chat)
  if chat and chat.ui:is_visible() then
    chat.ui:resume_following()
    api.nvim_win_call(chat.ui.winnr, function()
      vim.cmd("normal! zb")
    end)
  end
end

function M.hints(bufnr)
  local request = pending[bufnr]
  return request and request.hints
end

-- Winbar clicks must target the chat under the mouse, even in a background window.
local function click(index, clicks, button)
  if button ~= "l" or clicks ~= 1 then
    return
  end
  local mouse = vim.fn.getmousepos()
  for _, current in pairs(pending) do
    if current.input.winnr == mouse.winid and current.actions[index] then
      vim.schedule(current.actions[index])
      return
    end
  end
end

local function request(chat, opts)
  local labels = require("codecompanion.interactions.chat.tools.labels")
  local calls = require("codecompanion.interactions.chat.ui.tool_calls")
  local utils = require("codecompanion.utils")
  local bufnr = chat.bufnr
  M.clear(bufnr)
  local choices = opts.choices
  if opts.call_id then
    table.insert(
      choices,
      labels.build_choice("view", function()
        calls.open(chat, { call_id = opts.call_id })
      end)
    )
  end

  local title = opts.title and ("**" .. opts.title .. "**\n") or ""
  local last = chat:add_buf_message({
    role = require("codecompanion.config").constants.LLM_ROLE,
    content = "\n\n" .. title .. (opts.prompt or "") .. "\n",
  })
  if opts.call_id and opts.prompt and last then
    local row = last - #vim.split(opts.prompt, "\n")
    calls.mark(chat, { line_number = row, call_id = opts.call_id })
  end

  local current = {
    buffers = chat.prompt:get_bufnrs(),
    input = chat.ui.input,
    choices = choices,
    hints = {},
    actions = {},
  }
  pending[bufnr] = current
  local function finish(label)
    if pending[bufnr] ~= current then
      return
    end
    M.clear(bufnr)
    chat:add_buf_message({ content = (labels.is_rejection(label) and "✗ " or "✓ ") .. label .. "\n\n" })
    utils.fire("ToolApprovalFinished", { bufnr = bufnr, choice = label })
    M.follow(chat)
  end

  for index, choice in ipairs(choices) do
    current.hints[choice.label] = index
    local function select_choice()
      if pending[bufnr] ~= current then
        return
      end
      if not choice.preview then
        finish(choice.label)
      end
      choice.callback()
    end
    current.actions[index] = select_choice
    for _, buf in ipairs(current.buffers) do
      vim.keymap.set({ "n", "i" }, choice.keymap, select_choice, { buffer = buf, desc = choice.label, nowait = true })
    end
  end
  utils.fire("ToolApprovalRequested", { bufnr = bufnr, name = opts.name })
  M.follow(chat)
  return finish
end

function M.setup()
  _G.AIApprovalClick = click
  require("codecompanion.interactions.chat.helpers.approval_prompt").request = request
end

return M

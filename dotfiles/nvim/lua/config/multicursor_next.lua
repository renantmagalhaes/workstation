-- VS Code style Ctrl+D / Ctrl+Shift+L on top of Neovim 0.13's native multicursor.
-- Adapted from https://gist.github.com/JakovFreund/2216528e89ab2dbdfc1e786ea0a3b3d1
-- (Ctrl+D is the exit dialog here, and s/S belong to flash, so Alt+n / Alt+N are used instead.)
--
--   Normal  <A-n>  add a cursor at the word under the cursor and jump to its next whole-word match
--   Visual  <A-n>  add a cursor for the selection and select the next match of the exact text
--   Visual  <A-N>  a cursor on every match of the selection
--
-- Matching is exact: case-sensitive (ignores 'ignorecase'), literal (no regex), multi-line selections work.
local keys = {
  next_word = "<A-n>", -- normal mode: add cursor, go to next match of word
  next_selection = "<A-n>", -- visual mode: add cursor, go to next match of selection
  all_selection = "<A-N>", -- visual mode: cursor on every match of selection
}

if vim.fn.has("nvim-0.13") == 0 then
  return
end

local mc_ns = vim.api.nvim_create_namespace("nvim.multicursor")

-- Move the primary cursor onto an extra cursor's position, removing that extra cursor
local function take_primary(lnum, col)
  vim.api.nvim_win_set_cursor(0, { lnum, col })
  for _, m in ipairs(vim.api.nvim_buf_get_extmarks(0, mc_ns, { lnum - 1, col }, { lnum - 1, col }, {})) do
    vim.api.nvim_buf_del_extmark(0, mc_ns, m[1])
  end
end

-- Normal mode: add a cursor at the current word, jump to its next whole-word match.
vim.keymap.set("n", keys.next_word, function()
  local word = vim.fn.expand("<cword>")
  if word == "" then
    return
  end
  -- like `*`, but exact case regardless of 'ignorecase'
  local pat = [[\V\C\<]] .. vim.fn.escape(word, [[\]]) .. [[\>]]
  -- <cword> may sit to the right of the cursor, so fall back to searching forward on the line
  local line = vim.fn.line(".")
  local pos = vim.fn.searchpos(pat, "bcnW", line)
  if pos[1] == 0 or pos[2] + #word <= vim.fn.col(".") then
    pos = vim.fn.searchpos(pat, "cnW", line)
  end
  if pos[1] == 0 then
    return
  end
  vim.bo.follow = false -- off during the jump, so only the primary moves
  vim.api.nvim_buf_set_extmark(0, mc_ns, pos[1] - 1, pos[2] - 1, {})
  vim.api.nvim_win_set_cursor(0, { pos[1], pos[2] - 1 }) -- so `n` below starts from this word
  vim.fn.setreg("/", pat)
  vim.v.searchforward = 1
  vim.cmd("normal! n")
  -- wrapped around onto an existing cursor: the primary takes its place
  local r, c = unpack(vim.api.nvim_win_get_cursor(0))
  take_primary(r, c)
  vim.bo.follow = true
end, { desc = "Multicursor: add cursor and go to next match" })

-- Set the search pattern to the exact selected text. Returns selection start, end, pattern.
local function select_pattern()
  local s, e = vim.fn.getpos("v"), vim.fn.getpos(".")
  if s[2] > e[2] or (s[2] == e[2] and s[3] > e[3]) then
    s, e = e, s
  end
  local text = vim.fn.getregion(s, e, { type = vim.fn.mode() })
  local escaped = vim.tbl_map(function(l)
    return vim.fn.escape(l, [[\]])
  end, text)
  vim.fn.setreg("/", [[\V\C]] .. table.concat(escaped, [[\n]]))
  vim.bo.follow = false
  return s, e, vim.fn.getreg("/")
end

-- Add a cursor for the selection and select the next match.
-- Cursors are placed with the native `zq` operator (not the extmark API), because only
-- `zq` gives each cursor its own selection (neovim/neovim#42258).
vim.keymap.set("x", keys.next_selection, function()
  local s, e, pat = select_pattern()
  vim.api.nvim_win_set_cursor(0, { e[2], e[3] - 1 })
  local m = vim.fn.searchpos(pat, "W")
  if m[1] == 0 then -- no further match: keep the selection as it was
    vim.cmd("normal! \27gv")
    vim.bo.follow = true
    return
  end
  local me = vim.fn.searchpos(pat, "cenW")
  -- run zq over the range from the first selection to the end of the new match
  vim.cmd("normal! \27")
  vim.api.nvim_buf_set_mark(0, "<", s[2], s[3] - 1, {})
  vim.api.nvim_buf_set_mark(0, ">", me[1], me[2] - 1, {})
  vim.cmd("normal! gvzqgn")
  take_primary(m[1], m[2] - 1)
  vim.cmd("normal! gn\27") -- the primary's own `gv` area is the new match
  vim.bo.follow = true
  -- Sent as if typed, so it repeats at every cursor and each one reselects its match.
  vim.api.nvim_feedkeys("gv", "n", false)
end, { desc = "Multicursor: add cursor and go to next match of selection" })

-- A cursor on every match of the selection.
vim.keymap.set("x", keys.all_selection, function()
  local s = select_pattern()
  vim.cmd("normal! \27")
  local view = vim.fn.winsaveview()
  vim.cmd("normal! ggVGzqgn")
  vim.fn.winrestview(view)
  take_primary(s[2], s[3] - 1)
  vim.cmd("normal! gn\27") -- the primary's own `gv` area is its match
  vim.bo.follow = true
  vim.api.nvim_feedkeys("gv", "n", false) -- as if typed: selects the match at every cursor
end, { desc = "Multicursor: add cursor at every match of selection" })

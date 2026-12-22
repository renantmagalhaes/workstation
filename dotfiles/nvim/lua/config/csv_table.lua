-- CSV / TSV table viewer
--
-- :CsvTable [file]   (or <leader>vt)  shows the current buffer (or a file) as an aligned table
-- in a read-only scratch buffer. The header row stays pinned (winbar) while scrolling vertically
-- and follows horizontal scrolling. Long cells are truncated; <CR> shows the full cell.
--
-- Keys in the table buffer:
--   q / <Esc>   back to the CSV          r   re-read the source buffer
--   <CR>        full cell in a float     y   yank the cell under the cursor
--   <Tab> / <S-Tab>  next / previous column
--   s           sort by column (asc -> desc -> original order)
--   > / <       widen / narrow the max column width (+ / - also work)
--   ?           show this list in a popup
local M = {}

local fn = vim.fn
local api = vim.api

local DEFAULT_MAX_W = 40
local NS = api.nvim_create_namespace("csv_table")
local PALETTE = { "#e06c75", "#e5c07b", "#98c379", "#56b6c2", "#61afef", "#c678dd", "#d19a66", "#8ec07c", "#d3869b", "#83a598" }
local NCOLORS = #PALETTE
local WIN_OPTS = {
  "wrap", "cursorline", "number", "relativenumber", "signcolumn", "winbar", "winhighlight",
  "list", "foldcolumn", "statuscolumn", "colorcolumn", "sidescrolloff",
}

---@type table<integer, table> table-buffer -> state
local states = {}

-- ── parsing ────────────────────────────────────────────────────────────────

local function detect_delim(text, path)
  if path and path:lower():match("%.tsv$") then
    return "\t"
  end
  local first = text:match("^[^\r\n]*") or ""
  first = first:gsub('"[^"]*"', "") -- ignore quoted commas
  local best, best_n = ",", 0
  for _, d in ipairs({ ",", ";", "\t", "|" }) do
    local _, n = first:gsub(d == "|" and "%|" or d, "")
    if n > best_n then
      best, best_n = d, n
    end
  end
  return best
end

--- RFC 4180 parser (quoted fields, escaped quotes, embedded newlines, CRLF).
local function parse(text, delim)
  local rows, row = {}, {}
  local i, n = 1, #text
  local stop = "[" .. (delim == "\t" and "\t" or ("%" .. delim)) .. "\r\n]"
  local function push()
    if not (#row == 1 and row[1] == "") then
      rows[#rows + 1] = row
    end
    row = {}
  end
  while i <= n do
    local field
    if text:sub(i, i) == '"' then
      local parts, j = {}, i + 1
      while true do
        local q = text:find('"', j, true)
        if not q then
          parts[#parts + 1] = text:sub(j)
          j = n + 1
          break
        end
        parts[#parts + 1] = text:sub(j, q - 1)
        if text:sub(q + 1, q + 1) == '"' then
          parts[#parts + 1] = '"'
          j = q + 2
        else
          j = q + 1
          break
        end
      end
      local e = text:find(stop, j) or (n + 1)
      if e > j then
        parts[#parts + 1] = text:sub(j, e - 1)
      end
      field, i = table.concat(parts), e
    else
      local e = text:find(stop, i) or (n + 1)
      field, i = text:sub(i, e - 1), e
    end
    row[#row + 1] = field
    local c = text:sub(i, i)
    if c == delim then
      i = i + 1
      if i > n then
        row[#row + 1] = ""
      end
    elseif c == "\r" or c == "\n" then
      if c == "\r" and text:sub(i + 1, i + 1) == "\n" then
        i = i + 1
      end
      i = i + 1
      push()
    end
  end
  if #row > 0 then
    push()
  end
  return rows
end

-- ── layout ─────────────────────────────────────────────────────────────────

local function dwidth(s)
  if not s:find("[\128-\255]") then
    return #s
  end
  return fn.strdisplaywidth(s)
end

local function clean(s)
  return (s:gsub("\r?\n", "⏎"):gsub("\t", " "))
end

--- Truncate `s` to display width `w` with an ellipsis, then pad to exactly `w`.
local function fit(s, w, right)
  s = clean(s)
  local dw = dwidth(s)
  if dw > w then
    s = fn.strcharpart(s, 0, w - 1)
    while dwidth(s) > w - 1 do
      s = fn.strcharpart(s, 0, fn.strchars(s) - 1)
    end
    s = s .. "…"
    dw = dwidth(s)
  end
  local pad = string.rep(" ", w - dw)
  return right and (pad .. s) or (s .. pad)
end

local function is_numeric(s)
  return s ~= "" and tonumber((s:gsub("[%%,]", ""))) ~= nil
end

local function compute_layout(st)
  local rows, maxw = st.rows, st.maxw
  local ncols = 0
  for _, r in ipairs(rows) do
    ncols = math.max(ncols, #r)
  end
  local widths, numeric = {}, {}
  for k = 1, ncols do
    widths[k], numeric[k] = 1, true
  end
  for ri, r in ipairs(rows) do
    for k = 1, ncols do
      local v = r[k] or ""
      local w = math.min(maxw, dwidth(clean(v)))
      if w > widths[k] then
        widths[k] = w
      end
      if ri > 1 and v ~= "" and numeric[k] and not is_numeric(v) then
        numeric[k] = false
      end
    end
  end
  st.ncols, st.widths, st.numeric = ncols, widths, numeric
  st.rnw = math.max(1, #tostring(#rows))

  -- 1-based virtual column ranges of every column block (padding included)
  local cols, pos = {}, st.rnw + 2 + 1 -- row-number block + one separator
  for k = 1, ncols do
    cols[k] = { s = pos + 1, e = pos + widths[k] + 2 }
    pos = pos + widths[k] + 2 + 1
  end
  st.cols = cols
end

--- Returns the line plus the byte range {start, end} of every column block (for coloring).
local function build_line(st, cells, rn)
  local out = { " " .. fit(rn, st.rnw, true) .. " " }
  local ranges, bytes = {}, #out[1]
  for k = 1, st.ncols do
    local piece = " " .. fit(cells[k] or "", st.widths[k], st.numeric[k] and st.cur_is_data) .. " "
    out[#out + 1] = piece
    bytes = bytes + #"│" -- separator
    ranges[k] = { bytes, bytes + #piece }
    bytes = bytes + #piece
  end
  return table.concat(out, "│"), ranges
end

-- ── rendering ──────────────────────────────────────────────────────────────

local function sorted_order(st)
  local order = {}
  for i = 2, #st.rows do
    order[#order + 1] = i
  end
  local s = st.sort
  if s then
    local k, desc = s.col, s.desc
    local num = st.numeric[k]
    table.sort(order, function(a, b)
      local x, y = st.rows[a][k] or "", st.rows[b][k] or ""
      local lt
      if num and x ~= "" and y ~= "" then
        lt = tonumber((x:gsub("[%%,]", ""))) < tonumber((y:gsub("[%%,]", "")))
      else
        lt = x:lower() < y:lower()
      end
      if x == y then
        return a < b
      end
      if desc then
        return not lt
      end
      return lt
    end)
  end
  return order
end

local function render(buf)
  local st = states[buf]
  compute_layout(st)

  st.cur_is_data = false
  local header = vim.deepcopy(st.rows[1] or {})
  if st.sort then -- mark the sorted column
    header[st.sort.col] = (header[st.sort.col] or "") .. (st.sort.desc and " ▼" or " ▲")
  end
  st.header_line = build_line(st, header, "#")

  st.cur_is_data = true
  local order = sorted_order(st)
  local lines, line_ranges = {}, {}
  for idx, ri in ipairs(order) do
    lines[idx], line_ranges[idx] = build_line(st, st.rows[ri], tostring(ri - 1))
  end
  if #lines == 0 then
    lines[1] = ""
  end
  st.order = order

  vim.bo[buf].modifiable = true
  api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  vim.bo[buf].modifiable = false

  api.nvim_buf_clear_namespace(buf, NS, 0, -1)
  local rn_bytes = st.rnw + 2
  for l = 0, #lines - 1 do
    api.nvim_buf_set_extmark(buf, NS, l, 0, { end_col = rn_bytes, hl_group = "LineNr" })
    for k, r in ipairs(line_ranges[l + 1] or {}) do
      api.nvim_buf_set_extmark(buf, NS, l, r[1], {
        end_col = r[2],
        hl_group = "CsvTableCol" .. ((k - 1) % NCOLORS + 1),
        priority = 50, -- below cursorline/visual/search
      })
    end
  end
end

--- Pinned header text, shifted by the window's horizontal scroll.
function M.winbar(win)
  win = win or vim.g.statusline_winid or api.nvim_get_current_win()
  local buf = api.nvim_win_get_buf(win)
  local st = states[buf]
  if not st then
    return ""
  end
  local left = api.nvim_win_call(win, function()
    return fn.winsaveview().leftcol
  end)
  -- cut to the window width ourselves, otherwise the bar truncates from the left
  local width = api.nvim_win_get_width(win)
  local out, line = {}, st.header_line
  local function emit(group, a, b) -- chars [a, b) of the header, clipped to the visible part
    a, b = math.max(a, left), math.min(b, left + width)
    if b > a then
      out[#out + 1] = "%#" .. group .. "#" .. fn.strcharpart(line, a, b - a):gsub("%%", "%%%%")
    end
  end
  emit("CsvTableHeader", 0, st.rnw + 2)
  for k, c in ipairs(st.cols) do
    emit("CsvTableHeader", c.s - 2, c.s - 1) -- the separator
    emit("CsvTableHdr" .. ((k - 1) % NCOLORS + 1), c.s - 1, c.e)
  end
  return table.concat(out) .. "%#CsvTableHeader#"
end

-- ── interaction ────────────────────────────────────────────────────────────

local function current_cell(buf)
  local st = states[buf]
  local lnum = fn.line(".")
  local ri = st.order[lnum]
  if not ri then
    return
  end
  local vc, col = fn.virtcol("."), 1
  for k, c in ipairs(st.cols) do
    if c.s <= vc then
      col = k
    end
  end
  return ri, col
end

local function show_cell(buf)
  local st = states[buf]
  local ri, col = current_cell(buf)
  if not ri then
    return
  end
  local text = st.rows[ri][col] or ""
  local lines = vim.split(text, "\r?\n")
  local width = 20
  for _, l in ipairs(lines) do
    width = math.max(width, dwidth(l))
  end
  width = math.min(width, 100, vim.o.columns - 6)
  local fbuf = api.nvim_create_buf(false, true)
  api.nvim_buf_set_lines(fbuf, 0, -1, false, lines)
  vim.bo[fbuf].bufhidden = "wipe"
  local height = 0
  for _, l in ipairs(lines) do
    height = height + math.max(1, math.ceil(dwidth(l) / width))
  end
  local title = " " .. clean(st.rows[1][col] or ("col " .. col)) .. " "
  local fwin = api.nvim_open_win(fbuf, true, {
    relative = "cursor",
    row = 1,
    col = 0,
    width = width,
    height = math.min(height, 20),
    style = "minimal",
    border = "rounded",
    title = title,
    title_pos = "left",
  })
  vim.wo[fwin].wrap = true
  vim.wo[fwin].linebreak = true
  local function close()
    if api.nvim_win_is_valid(fwin) then
      api.nvim_win_close(fwin, true)
    end
  end
  for _, k in ipairs({ "q", "<Esc>", "<CR>" }) do
    vim.keymap.set("n", k, close, { buffer = fbuf, nowait = true })
  end
  api.nvim_create_autocmd("BufLeave", { buffer = fbuf, once = true, callback = close })
end

local function goto_col(buf, delta)
  local st = states[buf]
  local _, col = current_cell(buf)
  col = (col or 1) + delta
  if col < 1 or col > st.ncols then
    return
  end
  local lnum = fn.line(".")
  fn.cursor(lnum, fn.virtcol2col(0, lnum, st.cols[col].s + 1))
end

local function rerender_keep_cursor(buf)
  local pos = api.nvim_win_get_cursor(0)
  render(buf)
  pos[1] = math.min(pos[1], api.nvim_buf_line_count(buf))
  pcall(api.nvim_win_set_cursor, 0, pos)
  vim.cmd("redrawstatus")
end

local function sort_column(buf)
  local st = states[buf]
  local _, col = current_cell(buf)
  if not col then
    return
  end
  if not st.sort or st.sort.col ~= col then
    st.sort = { col = col, desc = false }
  elseif not st.sort.desc then
    st.sort.desc = true
  else
    st.sort = nil
  end
  rerender_keep_cursor(buf)
end

local function refresh(buf)
  local st = states[buf]
  if not api.nvim_buf_is_valid(st.src) then
    return vim.notify("CsvTable: source buffer is gone", vim.log.levels.WARN)
  end
  local text = table.concat(api.nvim_buf_get_lines(st.src, 0, -1, false), "\n")
  st.rows = parse(text, st.delim)
  rerender_keep_cursor(buf)
end

local function close(buf)
  local st = states[buf]
  local win = api.nvim_get_current_win()
  if st and api.nvim_buf_is_valid(st.src) then
    api.nvim_win_set_buf(win, st.src)
  else
    vim.cmd("bprevious")
  end
end

local HELP = {
  "  CSV table                         ",
  "",
  "  <CR>          full cell in a float",
  "  <Tab>/<S-Tab> next / previous column",
  "  s             sort by column (asc > desc > off)",
  "  > / <         wider / narrower columns",
  "  y             yank cell",
  "  r             re-read the source buffer",
  "  /  n  N       search (native)",
  "  q / <Esc>     back to the CSV",
  "  ?             this help",
  "",
  "  Cell float: q / <Esc> / <CR> closes",
}

local function show_help()
  local hbuf = api.nvim_create_buf(false, true)
  api.nvim_buf_set_lines(hbuf, 0, -1, false, HELP)
  vim.bo[hbuf].bufhidden = "wipe"
  local width = 0
  for _, l in ipairs(HELP) do
    width = math.max(width, dwidth(l))
  end
  local hwin = api.nvim_open_win(hbuf, true, {
    relative = "editor",
    row = math.max(0, math.floor((vim.o.lines - #HELP) / 2) - 1),
    col = math.max(0, math.floor((vim.o.columns - width - 2) / 2)),
    width = width + 2,
    height = #HELP,
    style = "minimal",
    border = "rounded",
    title = " Help ",
    title_pos = "center",
  })
  local function close()
    if api.nvim_win_is_valid(hwin) then
      api.nvim_win_close(hwin, true)
    end
  end
  for _, k in ipairs({ "q", "<Esc>", "<CR>", "?" }) do
    vim.keymap.set("n", k, close, { buffer = hbuf, nowait = true })
  end
  api.nvim_create_autocmd("BufLeave", { buffer = hbuf, once = true, callback = close })
end

local function setup_highlights()
  local function hl(name)
    return api.nvim_get_hl(0, { name = name, link = false })
  end
  api.nvim_set_hl(0, "CsvTableHeader", {
    fg = hl("Title").fg or hl("Normal").fg,
    bg = hl("CursorLine").bg or hl("Normal").bg,
    bold = true,
  })
  api.nvim_set_hl(0, "CsvTableSep", { link = "Comment", default = true })
  local bg = hl("CursorLine").bg or hl("Normal").bg
  for i, color in ipairs(PALETTE) do
    api.nvim_set_hl(0, "CsvTableCol" .. i, { fg = color })
    api.nvim_set_hl(0, "CsvTableHdr" .. i, { fg = color, bg = bg, bold = true })
  end
end

-- ── entry point ────────────────────────────────────────────────────────────

---@param path? string  read this file instead of the current buffer
function M.open(path)
  local src = api.nvim_get_current_buf()
  local text, name
  if path and path ~= "" then
    path = fn.expand(path)
    if fn.filereadable(path) == 0 then
      return vim.notify("CsvTable: cannot read " .. path, vim.log.levels.ERROR)
    end
    text, name = table.concat(fn.readfile(path), "\n"), path
  else
    if vim.b[src].csv_table_source then
      return -- already looking at a table
    end
    text, name = table.concat(api.nvim_buf_get_lines(src, 0, -1, false), "\n"), api.nvim_buf_get_name(src)
  end
  if text == "" then
    return vim.notify("CsvTable: nothing to show", vim.log.levels.WARN)
  end

  local delim = detect_delim(text, name)
  local rows = parse(text, delim)
  if #rows == 0 then
    return vim.notify("CsvTable: no rows found", vim.log.levels.WARN)
  end

  setup_highlights()
  local win = api.nvim_get_current_win()
  local buf = api.nvim_create_buf(false, true)
  states[buf] = { src = src, rows = rows, delim = delim, maxw = DEFAULT_MAX_W }
  -- no extension in the name, so rainbow_csv does not re-detect it as a CSV buffer
  local base = fn.fnamemodify(name, ":t:r")
  pcall(api.nvim_buf_set_name, buf, "table://" .. (base ~= "" and base or "csv"))
  vim.bo[buf].buftype = "nofile"
  vim.bo[buf].bufhidden = "wipe"
  vim.bo[buf].swapfile = false
  vim.bo[buf].filetype = "csvtable"
  vim.b[buf].csv_table_source = src
  vim.b[buf].snacks_indent = false
  vim.b[buf].minianimate_disable = true

  render(buf)
  api.nvim_win_set_buf(win, buf)

  -- window-local look, restored when the table leaves the window
  local saved = {}
  for _, o in ipairs(WIN_OPTS) do
    saved[o] = vim.wo[win][o]
  end
  local wo = vim.wo[win]
  wo.wrap, wo.cursorline, wo.number, wo.relativenumber = false, true, false, false
  wo.signcolumn, wo.foldcolumn, wo.statuscolumn, wo.colorcolumn, wo.list = "no", "0", "", "", false
  wo.sidescrolloff = 4
  wo.winbar = "%!v:lua.require'config.csv_table'.winbar()"
  wo.winhighlight = "WinBar:CsvTableHeader,WinBarNC:CsvTableHeader"

  vim.cmd([[
    syntax clear
    syntax match CsvTableSep /│/
    highlight default link CsvTableSep Comment
  ]])

  local group = api.nvim_create_augroup("CsvTable" .. buf, { clear = true })
  api.nvim_create_autocmd("BufWinLeave", {
    group = group,
    buffer = buf,
    callback = function()
      for _, w in ipairs(fn.win_findbuf(buf)) do
        for o, v in pairs(saved) do
          pcall(function()
            vim.wo[w][o] = v
          end)
        end
      end
    end,
  })
  api.nvim_create_autocmd("BufWipeout", {
    group = group,
    buffer = buf,
    callback = function()
      states[buf] = nil
      pcall(api.nvim_del_augroup_by_id, group)
    end,
  })
  api.nvim_create_autocmd("WinScrolled", {
    group = group,
    callback = function()
      if states[buf] and fn.bufwinid(buf) ~= -1 then
        -- lualine owns the winbar: ask it to re-render so the header follows horizontal scroll
        local ok, lualine = pcall(require, "lualine")
        if ok then
          pcall(lualine.refresh, { place = { "winbar" } })
        end
        vim.cmd("redrawstatus")
      end
    end,
  })

  local function map(lhs, f, desc)
    vim.keymap.set("n", lhs, f, { buffer = buf, nowait = true, silent = true, desc = "CsvTable: " .. desc })
  end
  map("q", function() close(buf) end, "close")
  map("<Esc>", function() close(buf) end, "close")
  map("r", function() refresh(buf) end, "refresh")
  map("<CR>", function() show_cell(buf) end, "show full cell")
  map("<Tab>", function() goto_col(buf, 1) end, "next column")
  map("<S-Tab>", function() goto_col(buf, -1) end, "previous column")
  map("s", function() sort_column(buf) end, "sort by column")
  map("y", function()
    local ri, col = current_cell(buf)
    if ri then
      fn.setreg("+", states[buf].rows[ri][col] or "")
      fn.setreg('"', states[buf].rows[ri][col] or "")
      vim.notify("Yanked cell")
    end
  end, "yank cell")
  map("?", show_help, "help")
  local function wider()
    states[buf].maxw = states[buf].maxw + 10
    rerender_keep_cursor(buf)
  end
  local function narrower()
    states[buf].maxw = math.max(10, states[buf].maxw - 10)
    rerender_keep_cursor(buf)
  end
  -- `>` / `<` are the primary keys; `+` / `-` kept as aliases
  for _, k in ipairs({ ">", "+", "=" }) do
    map(k, wider, "wider columns")
  end
  for _, k in ipairs({ "<", "-", "_" }) do
    map(k, narrower, "narrower columns")
  end

  vim.cmd("redrawstatus")
  vim.notify("CSV table: ? for help, q to close", vim.log.levels.INFO)
end

function M.setup()
  api.nvim_create_user_command("CsvTable", function(opts)
    M.open(opts.args)
  end, { nargs = "?", complete = "file", desc = "View CSV/TSV as a table" })
  vim.keymap.set("n", "<leader>vt", function() M.open() end, { desc = "View CSV as Table", silent = true })
  api.nvim_create_autocmd("ColorScheme", { callback = setup_highlights })
end

-- exposed for tests
M._parse, M._detect_delim = parse, detect_delim

return M

-- Shared connection details for the OpenCode Go subscription (https://opencode.ai/docs/go/).
-- Used by the AI plugins (lua/plugins/ai.lua) and the :AI command (lua/config/ai.lua).
--
-- The API key is NEVER stored in this repo. It is read, in order, from:
--   1. the OPENCODE_API_KEY environment variable
--   2. the file ~/.config/opencode-go/api_key (outside the repo, chmod 600; `:AI setup` writes it)
local M = {}

M.base_url = "https://opencode.ai/inference/go/openai" -- OpenAI-compatible API (append /v1/...)
M.chat_url = M.base_url .. "/v1/chat/completions"
M.usage_url = "https://opencode.ai/inference/go/v1/usage"
M.models_url = "https://opencode.ai/inference/go/v1/models" -- public, no key needed
M.key_file = vim.fn.expand("~/.config/opencode-go/api_key")

-- OpenCode Go asks clients to send their own User-Agent, and rejects requests without a session id
M.user_agent = "nvim-ai/1.0"

local cached_key
local warned = false

---@return string? key, "env"|"file"|nil source
local function read_key()
  local key = vim.env.OPENCODE_API_KEY
  if key and vim.trim(key) ~= "" then
    return vim.trim(key), "env"
  end
  if vim.uv.fs_stat(M.key_file) then
    local ok, lines = pcall(vim.fn.readfile, M.key_file, "", 1)
    key = ok and lines[1] and vim.trim(lines[1]) or nil
    if key and key ~= "" then
      return key, "file"
    end
  end
  return nil, nil
end

---@param opts? { silent?: boolean } silent: don't warn when the key is missing
---@return string? key the API key, or nil when none is configured
function M.api_key(opts)
  if cached_key then
    return cached_key
  end
  local key = read_key()
  if not key then
    if not warned and not (opts and opts.silent) then
      warned = true
      vim.notify("AI is not set up yet. Run :AI setup to add your OpenCode Go key.", vim.log.levels.WARN, {
        title = "AI",
      })
    end
    return nil
  end
  cached_key = key
  return key
end

---Where the active key comes from: "env", "file" or nil
function M.key_source()
  local _, source = read_key()
  return source
end

---Only the last 4 characters, for status messages
function M.mask(key)
  return key and ("…" .. key:sub(-4)) or "none"
end

---Save the key to M.key_file (dir 700, file 600) and use it right away
---@return boolean ok, string? err
function M.save_key(key)
  local dir = vim.fs.dirname(M.key_file)
  vim.fn.mkdir(dir, "p", tonumber("700", 8))
  local fd, err = vim.uv.fs_open(M.key_file, "w", tonumber("600", 8))
  if not fd then
    return false, err
  end
  vim.uv.fs_write(fd, key .. "\n")
  vim.uv.fs_close(fd)
  vim.uv.fs_chmod(M.key_file, tonumber("600", 8)) -- in case the file already existed with wider permissions
  M.forget_key()
  return true
end

---Delete the saved key file
function M.remove_key()
  local ok = vim.uv.fs_stat(M.key_file) and os.remove(M.key_file)
  M.forget_key()
  return ok
end

---Drop the cached key so the next request re-reads env / file
function M.forget_key()
  cached_key = nil
  warned = false
end

---A random id for the `x-opencode-session` header (one per conversation / editor session)
---@return string
function M.new_session_id()
  local bytes = vim.uv.random(16)
  return (bytes:gsub(".", function(c)
    return string.format("%02x", c:byte())
  end))
end

---Async HTTP call with curl. The key goes through stdin, so it never shows up in the process list.
---@param key string
---@param url string
---@param body? table JSON body (POST), or nil for GET
---@param cb fun(res: { code: integer?, json: table?, body: string, err: string?, ms: integer })
function M.request(key, url, body, cb)
  local args = {
    "curl",
    "-sS",
    "-m",
    "30",
    "-w",
    "\n%{http_code}",
    "-H",
    "@-", -- headers from stdin (Authorization)
    "-H",
    "User-Agent: " .. M.user_agent,
    "-H",
    "x-opencode-session: " .. M.new_session_id(),
  }
  if body then
    vim.list_extend(args, { "-H", "Content-Type: application/json", "--data-binary", vim.json.encode(body) })
  end
  table.insert(args, url)

  local start = vim.uv.hrtime()
  vim.system(
    args,
    { text = true, stdin = "Authorization: Bearer " .. key .. "\n" },
    vim.schedule_wrap(function(out)
      local ms = math.floor((vim.uv.hrtime() - start) / 1e6)
      local text, code = (out.stdout or ""):match("^(.*)\n(%d+)$")
      code = tonumber(code)
      if out.code ~= 0 or not code or code == 0 then
        return cb({
          err = vim.trim(out.stderr or "") ~= "" and vim.trim(out.stderr) or "network error",
          body = "",
          ms = ms,
        })
      end
      local ok, json = pcall(vim.json.decode, text)
      cb({ code = code, json = ok and json or nil, body = text, ms = ms })
    end)
  )
end

---Error message from an API response body (OpenAI / OpenCode error shapes)
function M.error_message(res)
  local e = res.json and res.json.error
  if type(e) == "table" then
    return e.message or e.type or res.body
  end
  return res.err or (res.body ~= "" and res.body) or ("HTTP " .. tostring(res.code))
end

---Fetch the 5-hour / weekly / monthly usage meters. Also the cheapest way to validate a key (401 = bad key).
---@param key string
---@param cb fun(res: { code: integer?, json: table?, body: string, err: string?, ms: integer })
function M.fetch_usage(key, cb)
  M.request(key, M.usage_url, nil, cb)
end

return M

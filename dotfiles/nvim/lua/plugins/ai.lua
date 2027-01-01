-- AI: inline autocomplete (minuet-ai) + chat / code generation (CodeCompanion)
-- Both talk to the OpenCode Go subscription; connection + API key handling live in lua/config/opencode_go.lua.
-- The key is read from $OPENCODE_API_KEY or ~/.config/opencode-go/api_key, never from this repo.
-- Run :AI setup inside Neovim to add it.

local ai = require("config.ai") -- models + autocomplete on/off rules + the :AI command

return {
  -- Ghost-text autocomplete (like Copilot / VS Code inline suggestions)
  {
    "milanglacier/minuet-ai.nvim",
    event = "InsertEnter",
    cmd = "Minuet",
    keys = {
      { "<leader>it", ai.toggle_autocomplete, desc = "Toggle AI autocomplete (all buffers)" },
    },
    config = function()
      local oc = require("config.opencode_go")
      local session_id = oc.new_session_id()

      require("minuet").setup({
        provider = "openai_compatible",
        n_completions = 1, -- one suggestion per request: faster and lighter on the usage allowance
        context_window = 12000, -- characters around the cursor sent with each request
        throttle = 1000,
        debounce = 400,
        request_timeout = 4,
        notify = "error",
        virtualtext = {
          auto_trigger_ft = {}, -- handled below, so secret files and special buffers are skipped
          show_on_completion_menu = false, -- nvim-cmp menu wins when both are available
          keymap = {
            accept = nil, -- <Tab> (see lua/plugins/cmp.lua)
            accept_line = "<A-l>",
            accept_word = "<A-w>",
            next = "<A-.>", -- next suggestion, or request one manually
            prev = "<A-,>",
            dismiss = "<A-e>",
          },
        },
        provider_options = {
          openai_compatible = {
            name = "OpenCode Go",
            end_point = oc.chat_url,
            -- minuet errors on an empty key, so send a placeholder; the request then fails with 401
            api_key = function()
              return oc.api_key() or "missing-opencode-go-key"
            end,
            model = ai.completion_model,
            stream = true,
            -- minuet's prompt rules + ours (see "Autocomplete output cleanup" in lua/config/ai.lua)
            system = {
              guidelines = require("minuet.config").default_system_prefix_first.guidelines .. ai.completion_guidelines,
            },
            optional = {
              max_tokens = 256,
              reasoning_effort = "none", -- thinking adds seconds of latency to every suggestion
            },
            transform = {
              function(req)
                req.headers["User-Agent"] = oc.user_agent
                req.headers["x-opencode-session"] = session_id
                return req
              end,
            },
          },
        },
      })

      -- Without a key, autocomplete stays off and this warns once to run :AI setup
      oc.api_key()
      vim.api.nvim_create_autocmd("FileType", {
        group = vim.api.nvim_create_augroup("AIAutocomplete", { clear = true }),
        callback = function(args)
          ai.refresh(args.buf)
        end,
      })
      -- Buffers opened before the plugin loaded (it loads on the first InsertEnter)
      ai.refresh_all()
      -- Fix up chat-model output: marker variants, ``` fences, re-typed existing lines
      ai.patch_minuet()
    end,
  },

  -- Chat, inline code generation, and agent tools
  {
    "olimorris/codecompanion.nvim",
    version = "^20.0.0",
    dependencies = {
      "nvim-lua/plenary.nvim",
      "nvim-treesitter/nvim-treesitter",
    },
    cmd = { "CodeCompanion", "CodeCompanionChat", "CodeCompanionActions", "CodeCompanionCmd" },
    init = function()
      -- Enter sends (see keymaps below), so give multi-line prompts another key for a new line.
      -- Shift+Enter needs a terminal that reports it (kitty does); Alt+Enter and Ctrl+J work everywhere.
      vim.api.nvim_create_autocmd("FileType", {
        group = vim.api.nvim_create_augroup("AIPromptNewline", { clear = true }),
        -- codecompanion_chat_input: the chat's input box; codecompanion_input: the inline prompt
        pattern = { "codecompanion", "codecompanion_chat_input", "codecompanion_input" },
        callback = function(args)
          for _, lhs in ipairs({ "<S-CR>", "<A-CR>" }) do
            vim.keymap.set("i", lhs, "<C-j>", { buf = args.buf, noremap = true, desc = "New line (Enter sends)" })
          end
        end,
      })
    end,
    keys = {
      { "<leader>ic", "<cmd>CodeCompanionChat Toggle<CR>", desc = "AI chat (toggle)" },
      { "<leader>in", "<cmd>CodeCompanionChat<CR>", desc = "AI new chat" },
      { "<leader>ia", "<cmd>CodeCompanionActions<CR>", mode = { "n", "v" }, desc = "AI actions palette" },
      { "<leader>ii", "<cmd>CodeCompanion<CR>", desc = "AI inline: generate code at cursor" },
      { "<leader>ii", ":CodeCompanion<CR>", mode = "v", desc = "AI inline: rewrite selection" },
      { "<leader>is", "<cmd>CodeCompanionChat Add<CR>", mode = "v", desc = "AI: add selection to chat" },
    },
    config = function(_, opts)
      require("codecompanion").setup(opts)
      require("config.ai_approval").setup()
    end,
    opts = function()
      local oc = require("config.opencode_go")
      local ui = require("config.ai_ui")
      return {
        adapters = {
          http = {
            opencode_go = function()
              return require("codecompanion.adapters").extend("openai_compatible", {
                formatted_name = "OpenCode Go",
                env = {
                  url = oc.base_url,
                  api_key = function()
                    return oc.api_key() or ""
                  end,
                },
                headers = {
                  ["User-Agent"] = oc.user_agent,
                  -- one stable id per adapter instance (each chat resolves its own adapter)
                  ["x-opencode-session"] = function(adapter)
                    adapter.opencode_session = adapter.opencode_session or oc.new_session_id()
                    return adapter.opencode_session
                  end,
                },
                schema = {
                  model = {
                    default = ai.chat_model,
                    choices = ai.chat_model_choices(), -- skip /v1/models, which also lists embedding and non-chat models
                  },
                },
              })
            end,
            opts = {
              show_presets = false, -- only offer OpenCode Go in the adapter picker
            },
          },
        },
        interactions = {
          shared = {
            keymaps = {
              accept_change = { modes = { n = "<M-y>" } },
              reject_change = { modes = { n = "<M-r>" } },
              always_accept = { modes = { n = "<M-a>" } },
              view_diff = { modes = { n = "<M-v>" } },
              cancel = { modes = { n = "<M-x>" } },
            },
          },
          chat = {
            adapter = "opencode_go",
            -- Short headers; lua/plugins/markdown.lua colors them (blue = you, purple = AI)
            roles = {
              user = ui.roles.user,
              llm = function()
                return ui.roles.llm
              end,
            },
            -- VS Code style: Enter sends while typing too (Shift+Enter / Alt+Enter = new line, see init)
            keymaps = { send = { modes = { n = { "<CR>", "<C-s>" }, i = { "<CR>", "<C-s>" } } } },
            opts = {
              -- CodeCompanion's default prompt + one formatting rule: `##` is reserved for the
              -- You / AI message headers, which the chat draws as colored bars (lua/plugins/markdown.lua)
              system_prompt = function(ctx)
                return ctx.default_system_prompt
                  .. "\n\nFormatting: never use level 1 or 2 Markdown headings (# or ##) in your replies;"
                  .. " use ### or smaller for section titles."
              end,
              -- Tells the model that "this script" means the file the chat was opened from
              -- (attached automatically, see "Chat context" in lua/config/ai.lua)
              prompt_decorator = function(content)
                return ai.decorate_prompt(content)
              end,
            },
            tools = {
              opts = {
                -- Every chat can read, search, create and edit files (CodeCompanion's "files" group) without
                -- typing @{files}. Safety prompts stay on: reads ask first,
                -- each edit shows a diff to confirm, deletes always ask. Shell commands are NOT included;
                -- type @{agent} in a message for those.
                default_tools = { "files" },
              },
            },
          },
          inline = { adapter = { name = "opencode_go", model = ai.chat_model } },
          cmd = { adapter = "opencode_go" },
          background = { adapter = "opencode_go" },
        },
        display = {
          -- Keep even large edits in the transcript. Alt-v opens the full view on demand.
          diff = { threshold_for_chat = math.huge },
          -- The inline prompt box (and other CodeCompanion input boxes): Enter sends there too
          input = {
            keymaps = { send = { modes = { n = { "<CR>", "<C-s>" }, i = { "<CR>", "<C-s>" } } } },
          },
          -- Conversation on top, your input box below it, a status bar in between (lua/config/ai_ui.lua)
          chat = {
            window = {
              layout = "vertical",
              position = "right",
              width = 0.4,
              opts = {
                breakindent = true,
                linebreak = true,
                wrap = true,
                -- a reading pane, not a code buffer: no gutter, numbers or cursorline
                number = false,
                relativenumber = false,
                signcolumn = "no",
                foldcolumn = "0",
                statuscolumn = " ", -- one column of left padding
                cursorline = false,
                colorcolumn = "",
                list = false,
                spell = false,
                fillchars = "eob: ,fold: ",
              },
            },
            input = { layout = "split", height = 8 },
            title = {
              position = "winbar", -- title + model above the conversation
              text = { winbar = ui.chat_winbar },
            },
            intro_message = ui.intro_message,
            start_in_insert_mode = true, -- opening the chat puts you in the input, ready to type
            fold_reasoning = true, -- the model's thinking stays folded (za to open)
            fold_context = false, -- keep the attached files visible at the top of the input box
            show_header_separator = false, -- render-markdown draws the header bars
            token_count = function(tokens)
              return string.format("  %s tokens", tokens >= 1000 and string.format("%.1fk", tokens / 1000) or tokens)
            end,
          },
        },
      }
    end,
  },
}

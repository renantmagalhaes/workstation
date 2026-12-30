-- Markdown Support, Live Preview & Paste Image
return {
  -- Rich inline markdown renderer (headings, tables, callouts, checkboxes, code badges)
  {
    "MeanderingProgrammer/render-markdown.nvim",
    dependencies = { "nvim-treesitter/nvim-treesitter", "nvim-tree/nvim-web-devicons" },
    ft = { "markdown", "codecompanion" }, -- also render the AI chat buffer (lua/plugins/ai.lua)
    opts = {
      file_types = { "markdown", "codecompanion" },
      heading = {
        enabled = true,
        sign = true,
        icons = { "󰲡 ", "󰲣 ", "󰲥 ", "󰲧 ", "󰲩 ", "󰲫 " },
      },
      code = {
        enabled = true,
        sign = false,
        style = "full",
        width = "block",
      },
      checkbox = {
        enabled = true,
      },
      bullet = {
        enabled = true,
      },
      table = {
        enabled = true,
        style = "full",
      },
      -- AI chat: each message starts with a full-width colored bar, blue for you, purple for the AI
      -- (role names and colors: lua/config/ai_ui.lua)
      overrides = {
        filetype = {
          codecompanion = {
            heading = {
              -- level 2 = message headers: thick bar (half-block lines above and below)
              border = { false, true, false },
              border_virtual = true,
              custom = {
                ai_user = {
                  pattern = require("config.ai_ui").header_patterns.user,
                  icon = "  ",
                  background = "AIChatUserBg",
                  foreground = "AIChatUser",
                },
                ai_llm = {
                  pattern = require("config.ai_ui").header_patterns.llm,
                  icon = " 󰚩 ",
                  background = "AIChatLLMBg",
                  foreground = "AIChatLLM",
                },
              },
            },
          },
        },
      },
    },
  },

  -- Markdown browser preview
  {
    "iamcco/markdown-preview.nvim",
    cmd = { "MarkdownPreviewToggle", "MarkdownPreview", "MarkdownPreviewStop" },
    build = "cd app && npm install && git restore .",
    init = function()
      vim.g.mkdp_filetypes = { "markdown" }
      vim.g.mkdp_auto_close = 1
    end,
    ft = { "markdown" },
    keys = {
      { "<leader>mp", "<cmd>MarkdownPreviewToggle<CR>", desc = "Toggle Markdown Preview" },
    },
  },

  -- Paste image from clipboard directly into Markdown files
  {
    "HakonHarnes/img-clip.nvim",
    cmd = "PasteImage",
    ft = { "markdown", "text" },
    -- Buffer-local to markdown/text so <leader>p does not shadow <leader>pj elsewhere
    keys = {
      { "<leader>p", "<cmd>PasteImage<CR>", desc = "Paste Clipboard Image", ft = { "markdown", "text" } },
      { "<leader>P", "<cmd>PasteImage<CR>", desc = "Paste Clipboard Image", ft = { "markdown", "text" } },
    },
    opts = {
      default = {
        dir_path = "assets/images",
        file_name = "%Y-%m-%d-%H-%M-%S",
        use_absolute_path = false,
        relative_to_current_file = true,
        prompt_for_file_name = false,
      },
    },
  },
}

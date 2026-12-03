-- Language Server Protocol (LSP) with On-Demand Per-File Auto-Installation
return {
  {
    "neovim/nvim-lspconfig",
    dependencies = {
      "williamboman/mason.nvim",
      "hrsh7th/cmp-nvim-lsp",
    },
    event = { "BufReadPre", "BufNewFile" },
    config = function()
      -- Setup Mason
      require("mason").setup({
        ui = {
          border = "rounded",
          icons = {
            package_installed = "✓",
            package_pending = "➜",
            package_uninstalled = "✗",
          },
        },
      })

      local cmp_nvim_lsp = require("cmp_nvim_lsp")
      local capabilities = cmp_nvim_lsp.default_capabilities()
      local is_nvim_011 = vim.fn.has("nvim-0.11") == 1

      -- Global LspAttach autocmd for keymaps & breadcrumbs
      vim.api.nvim_create_autocmd("LspAttach", {
        group = vim.api.nvim_create_augroup("UserLspConfig", { clear = true }),
        callback = function(event)
          local bufnr = event.buf
          local client = vim.lsp.get_client_by_id(event.data.client_id)
          if client and client.server_capabilities.documentSymbolProvider then
            local ok_navic, navic = pcall(require, "nvim-navic")
            if ok_navic then
              pcall(navic.attach, client, bufnr)
            end
          end

          local map = function(mode, lhs, rhs, desc)
            vim.keymap.set(mode, lhs, rhs, { buffer = bufnr, silent = true, desc = desc })
          end

          map("n", "K", vim.lsp.buf.hover, "Hover Documentation")
          map("n", "gd", vim.lsp.buf.definition, "Go to Definition")
          map("n", "gD", vim.lsp.buf.declaration, "Go to Declaration")
          map("n", "gy", vim.lsp.buf.type_definition, "Go to Type Definition")
          map("n", "gi", vim.lsp.buf.implementation, "Go to Implementation")
          map("n", "gr", vim.lsp.buf.references, "Find References")
          map("n", "<leader>rn", vim.lsp.buf.rename, "Rename Symbol")
          map({ "n", "v" }, "<leader>ca", vim.lsp.buf.code_action, "Code Action")
          map({ "n", "v" }, "<C-.>", vim.lsp.buf.code_action, "Code Action (VS Code Ctrl+.)")
          map({ "i", "n" }, "<C-S-Space>", vim.lsp.buf.signature_help, "Signature Help")
          map("i", "<C-k>", vim.lsp.buf.signature_help, "Signature Help")
          map("n", "<leader>ci", vim.lsp.buf.incoming_calls, "Incoming Calls")
          map("n", "<leader>co", vim.lsp.buf.outgoing_calls, "Outgoing Calls")

          -- VS Code function keys (Shift+F12 arrives as <F24> in some terminals).
          -- F2 / F12 are global in lua/config/keymaps.lua (with a no-LSP fallback).
          local function references()
            require("telescope.builtin").lsp_references()
          end
          map("n", "<S-F12>", references, "Find All References (Shift+F12)")
          map("n", "<F24>", references, "Find All References (Shift+F12)")
          map("n", "<C-F12>", vim.lsp.buf.implementation, "Go to Implementation (Ctrl+F12)")

          -- Inlay hints (inline types / parameter names, like VS Code). Toggle: <leader>uh
          if client and client:supports_method("textDocument/inlayHint") then
            vim.lsp.inlay_hint.enable(true, { bufnr = bufnr })
          end

          -- CodeLens (inline Run/Debug/References hints). Run: <leader>cL, Toggle: <leader>uc
          if client and client:supports_method("textDocument/codeLens") then
            if vim.b[bufnr].codelens_enabled == nil then
              vim.b[bufnr].codelens_enabled = true
            end
            if vim.lsp.codelens.enable then
              pcall(vim.lsp.codelens.enable, vim.b[bufnr].codelens_enabled, { bufnr = bufnr })
            else
              local cl_group = vim.api.nvim_create_augroup("UserCodeLens_" .. bufnr, { clear = true })
              vim.api.nvim_create_autocmd({ "BufEnter", "CursorHold", "InsertLeave" }, {
                group = cl_group,
                buffer = bufnr,
                callback = function()
                  if vim.b[bufnr].codelens_enabled ~= false then
                    pcall(vim.lsp.codelens.refresh, { bufnr = bufnr })
                  end
                end,
              })
              pcall(vim.lsp.codelens.refresh, { bufnr = bufnr })
            end
            map("n", "<leader>cL", vim.lsp.codelens.run, "Run CodeLens")
            map("n", "<leader>uc", function()
              local on = vim.b[bufnr].codelens_enabled ~= false
              vim.b[bufnr].codelens_enabled = not on
              if vim.lsp.codelens.enable then
                pcall(vim.lsp.codelens.enable, not on, { bufnr = bufnr })
              elseif on then
                pcall(vim.lsp.codelens.clear, nil, bufnr)
              else
                pcall(vim.lsp.codelens.refresh, { bufnr = bufnr })
              end
              vim.notify("CodeLens " .. (on and "off" or "on"), vim.log.levels.INFO)
            end, "Toggle CodeLens")
          end
          -- Diagnostics keys ([d, ]d, <leader>d) are global, in lua/config/keymaps.lua
        end,
      })

      -- Modern Diagnostic styling (Neovim 0.10+ / 0.11+ / 0.12+)
      vim.diagnostic.config({
        virtual_text = {
          prefix = "●",
          spacing = 4,
          -- Only show inline virtual text for errors; warnings/info/hints keep signs, underlines, and floats
          severity = { min = vim.diagnostic.severity.ERROR },
        },
        signs = {
          text = {
            [vim.diagnostic.severity.ERROR] = " ",
            [vim.diagnostic.severity.WARN] = " ",
            [vim.diagnostic.severity.HINT] = " ",
            [vim.diagnostic.severity.INFO] = " ",
          },
        },
        underline = true,
        update_in_insert = false,
        severity_sort = true,
        float = {
          border = "rounded",
          source = true,
        },
      })

      -- Server definitions and custom configurations
      local server_definitions = {
        lua_ls = {
          settings = {
            Lua = {
              diagnostics = { globals = { "vim" } },
              workspace = {
                checkThirdParty = false,
                library = {
                  [vim.fn.expand("$VIMRUNTIME/lua")] = true,
                  [vim.fn.stdpath("config") .. "/lua"] = true,
                },
              },
              telemetry = { enable = false },
              hint = { enable = true, arrayIndex = "Disable", setType = true },
            },
          },
        },
        bashls = {},
        pyright = {},
        ts_ls = {
          -- Inlay hints are opt-in in typescript-language-server (same settings as VS Code)
          settings = (function()
            local hints = {
              includeInlayParameterNameHints = "literals",
              includeInlayFunctionParameterTypeHints = true,
              includeInlayVariableTypeHints = false,
              includeInlayPropertyDeclarationTypeHints = true,
              includeInlayFunctionLikeReturnTypeHints = true,
              includeInlayEnumMemberValueHints = true,
            }
            return { typescript = { inlayHints = hints }, javascript = { inlayHints = hints } }
          end)(),
        },
        gopls = {
          settings = {
            gopls = {
              hints = {
                assignVariableTypes = true,
                compositeLiteralFields = true,
                constantValues = true,
                functionTypeParameters = true,
                parameterNames = true,
                rangeVariableTypes = true,
              },
            },
          },
        },
        html = {},
        cssls = {},
        jsonls = {},
        yamlls = {},
        dockerls = {},
        terraformls = {},
        clangd = {},
        rust_analyzer = {},
        sqls = {},
      }

      -- Filetype to Server & Mason package mapping
      local ft_to_server = {
        python = { server = "pyright", package = "pyright", bin = "pyright-langserver" },
        sh = { server = "bashls", package = "bash-language-server", bin = "bash-language-server" },
        bash = { server = "bashls", package = "bash-language-server", bin = "bash-language-server" },
        javascript = { server = "ts_ls", package = "typescript-language-server", bin = "typescript-language-server" },
        typescript = { server = "ts_ls", package = "typescript-language-server", bin = "typescript-language-server" },
        javascriptreact = { server = "ts_ls", package = "typescript-language-server", bin = "typescript-language-server" },
        typescriptreact = { server = "ts_ls", package = "typescript-language-server", bin = "typescript-language-server" },
        lua = { server = "lua_ls", package = "lua-language-server", bin = "lua-language-server" },
        go = { server = "gopls", package = "gopls", bin = "gopls" },
        html = { server = "html", package = "html-lsp", bin = "vscode-html-language-server" },
        css = { server = "cssls", package = "css-lsp", bin = "vscode-css-language-server" },
        json = { server = "jsonls", package = "json-lsp", bin = "vscode-json-language-server" },
        jsonc = { server = "jsonls", package = "json-lsp", bin = "vscode-json-language-server" },
        yaml = { server = "yamlls", package = "yaml-language-server", bin = "yaml-language-server" },
        dockerfile = { server = "dockerls", package = "dockerfile-language-server", bin = "docker-langserver" },
        terraform = { server = "terraformls", package = "terraform-ls", bin = "terraform-ls" },
        c = { server = "clangd", package = "clangd", bin = "clangd" },
        cpp = { server = "clangd", package = "clangd", bin = "clangd" },
        rust = { server = "rust_analyzer", package = "rust-analyzer", bin = "rust-analyzer" },
        sql = { server = "sqls", package = "sqls", bin = "sqls" },
      }

      local enabled_servers = {}

      -- Function to activate a server cleanly without deprecation warnings
      local function enable_lsp_server(server_name)
        if enabled_servers[server_name] then
          return
        end

        local def = server_definitions[server_name] or {}
        local opts = vim.deepcopy(def)
        opts.capabilities = capabilities

        if is_nvim_011 then
          -- Neovim 0.11+ / 0.12+ native API
          vim.lsp.config(server_name, opts)
          vim.lsp.enable(server_name)
        else
          local ok_lsp, lspconfig = pcall(require, "lspconfig")
          if ok_lsp and lspconfig[server_name] then
            lspconfig[server_name].setup(opts)
          end
        end

        enabled_servers[server_name] = true
      end

      -- On-demand automatic installer & launcher triggered ONLY when a file is opened
      local function check_and_start_lsp_for_buffer(bufnr)
        if not vim.api.nvim_buf_is_valid(bufnr) or vim.bo[bufnr].buftype ~= "" then
          return
        end
        local ft = vim.bo[bufnr].filetype
        local target = ft_to_server[ft]
        if not target then
          return
        end

        -- Check if language server binary is already executable
        if vim.fn.executable(target.bin) == 1 then
          enable_lsp_server(target.server)
          return
        end

        -- Auto-install via Mason on-demand (refreshes Mason registry if not cached yet)
        require("config.mason_ensure").ensure({
          {
            pkg = target.package,
            bin = target.bin,
            label = "LSP for " .. ft,
            on_ready = function()
              enable_lsp_server(target.server)
              for _, b in ipairs(vim.api.nvim_list_bufs()) do
                if vim.api.nvim_buf_is_loaded(b) and vim.bo[b].filetype == ft then
                  vim.api.nvim_exec_autocmds("FileType", { buffer = b })
                end
              end
            end,
          },
        })
      end

      -- Autocommand: Check & start LSP ONLY for the active file's language
      local lsp_auto_group = vim.api.nvim_create_augroup("LspOnDemandAutoInstall", { clear = true })
      vim.api.nvim_create_autocmd({ "FileType", "BufReadPost" }, {
        group = lsp_auto_group,
        callback = function(args)
          check_and_start_lsp_for_buffer(args.buf)
        end,
      })
    end,
  },
}

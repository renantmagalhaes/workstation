-- Code Formatting & Pretty JSON (Conform)
return {
  {
    "stevearc/conform.nvim",
    dependencies = { "williamboman/mason.nvim" },
    event = { "BufReadPost", "BufNewFile", "BufWritePre" },
    cmd = { "ConformInfo", "PrettyJson" },
    keys = {
      {
        "<leader>cf",
        function()
          require("conform").format({ async = true, lsp_format = "fallback" })
        end,
        mode = { "n", "v" },
        desc = "Format Document",
      },
      {
        "<leader>fm",
        function()
          require("conform").format({ async = true, lsp_format = "fallback" })
        end,
        mode = { "n", "v" },
        desc = "Format Document",
      },
      {
        "<leader>uf",
        function()
          local on = vim.g.autoformat ~= false
          vim.g.autoformat = not on
          vim.notify("Format on save " .. (on and "off" or "on"), vim.log.levels.INFO)
        end,
        desc = "Toggle Format on Save",
      },
      {
        "<leader>pj",
        function()
          vim.cmd("PrettyJson")
        end,
        desc = "Pretty JSON",
      },
    },
    config = function()
      local conform = require("conform")

      conform.setup({
        formatters_by_ft = {
          lua = { "stylua" },
          python = { "ruff_format", "black", stop_after_first = true },
          javascript = { "prettier", stop_after_first = true },
          typescript = { "prettier", stop_after_first = true },
          javascriptreact = { "prettier", stop_after_first = true },
          typescriptreact = { "prettier", stop_after_first = true },
          json = { "jq", "prettier", stop_after_first = true },
          jsonc = { "prettier", stop_after_first = true },
          yaml = { "prettier" },
          html = { "prettier" },
          css = { "prettier" },
          markdown = { "prettier" },
          sh = { "shfmt" },
          bash = { "shfmt" },
          go = { "gofmt" },
          c = { "clang-format" },
          cpp = { "clang-format" },
          rust = { "rustfmt" },
        },
        -- Format on save (toggle with <leader>uf or per-buffer vim.b[bufnr].autoformat = false)
        format_on_save = function(bufnr)
          -- Set while the file tree renames a file (lua/plugins/tree.lua)
          if vim.g.skip_format_on_save then
            return
          end
          if vim.g.autoformat == false or vim.b[bufnr].autoformat == false then
            return
          end
          local ignore_filetypes = { "sql" }
          if vim.tbl_contains(ignore_filetypes, vim.bo[bufnr].filetype) then
            return
          end
          return { timeout_ms = 500, lsp_format = "fallback" }
        end,
      })

      -- On-demand Mason installer for external formatters (skips tools already on PATH)
      local formatter_mason_map = {
        stylua = { pkg = "stylua", bin = "stylua" },
        ruff_format = { pkg = "ruff", bin = "ruff" },
        prettier = { pkg = "prettier", bin = "prettier" },
        jq = { pkg = "jq", bin = "jq" },
        shfmt = { pkg = "shfmt", bin = "shfmt" },
        ["clang-format"] = { pkg = "clang-format", bin = "clang-format" },
      }

      local function ensure_formatter_for_buf(bufnr)
        if not vim.api.nvim_buf_is_valid(bufnr) or vim.bo[bufnr].buftype ~= "" then
          return
        end
        local ft = vim.bo[bufnr].filetype
        local formatters = conform.formatters_by_ft[ft]
        if type(formatters) ~= "table" then
          return
        end
        -- Only install if none of the configured formatters are already executable
        local first_mason
        for _, name in ipairs(formatters) do
          if type(name) == "string" then
            local info = formatter_mason_map[name]
            local bin = info and info.bin or name
            if vim.fn.executable(bin) == 1 then
              return
            end
            if info and not first_mason then
              first_mason = info
            end
          end
        end
        if first_mason then
          require("config.mason_ensure").ensure({
            { pkg = first_mason.pkg, bin = first_mason.bin, label = "formatter" },
          })
        end
      end

      vim.api.nvim_create_autocmd({ "FileType", "BufReadPost" }, {
        group = vim.api.nvim_create_augroup("ConformAutoInstall", { clear = true }),
        callback = function(args)
          ensure_formatter_for_buf(args.buf)
        end,
      })
      vim.schedule(function()
        ensure_formatter_for_buf(vim.api.nvim_get_current_buf())
      end)

      -- Dedicated PrettyJson command (non-destructive if JSON is invalid)
      vim.api.nvim_create_user_command("PrettyJson", function()
        if vim.fn.executable("jq") == 1 or vim.fn.executable("prettier") == 1 then
          conform.format({
            formatters = { "jq", "prettier" },
            stop_after_first = true,
            lsp_format = "fallback",
          })
        elseif vim.fn.executable("python3") == 1 then
          local lines = vim.api.nvim_buf_get_lines(0, 0, -1, false)
          local res = vim.system({ "python3", "-m", "json.tool" }, {
            stdin = table.concat(lines, "\n"),
            text = true,
          }):wait()
          if res and res.code == 0 and res.stdout then
            local out = vim.split(res.stdout:gsub("\n$", ""), "\n", { plain = true })
            vim.api.nvim_buf_set_lines(0, 0, -1, false, out)
          else
            vim.notify("Invalid JSON: " .. (res and res.stderr or "parse error"), vim.log.levels.ERROR, { title = "PrettyJson" })
          end
        else
          conform.format({ lsp_format = "fallback" })
        end
      end, { desc = "Format current buffer as pretty JSON" })
    end,
  },
}

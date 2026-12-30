# Custom Neovim IDE Distribution

A fast, robust, low-maintenance Neovim configuration built for day-to-day software engineering without the instability and maintenance overhead of external distribution frameworks.

## ✨ Philosophy
- **Zero Bloat & Maintenance**: No upstream distribution framework overrides; no surprise auto-updates breaking your setup.
- **Pure `lazy.nvim`**: Automatic background update checker is disabled (`checker.enabled = false`) for deterministic stability.
- **Modern & Appealing Visuals**: Pill/capsule statusline, breadcrumbs bar, animated cursor trails, floating rounded inputs, and toast notifications matching Cyberdream.
- **VS Code Ergonomics**: Familiar keybindings (<kbd>Ctrl+s</kbd> save, <kbd>Ctrl+p</kbd> quick open, <kbd>Ctrl+/</kbd> comment, <kbd>Alt+↑/↓</kbd> move line, <kbd>F2</kbd>/<kbd>F12</kbd> LSP, <kbd>F5</kbd>/<kbd>F9</kbd>/<kbd>F10</kbd>/<kbd>F11</kbd> debugging, <kbd>Ctrl+b</kbd> sidebar, <kbd>Ctrl+f</kbd> buffer find, <kbd>Ctrl+d</kbd> quit with prompt, tabs, indent guides).
- **Full IDE Loop**: Debugger, test explorer, code folding, inlay hints, go-to-symbol, side-by-side git diff and merge-conflict resolution — all inside the editor.

---

## ⌨️ Keybindings Quick Reference

### General & File Operations
| Keymap | Action |
| --- | --- |
| <kbd>Ctrl+s</kbd> | Save file (Normal, Insert, Visual) |
| <kbd>Ctrl+d</kbd> | Exit Neovim (shows centered modal dialog with `[Yes]` `[No]` `[Cancel]` buttons if unsaved changes exist) |
| <kbd>Ctrl+a</kbd> | Select all text in buffer |
| <kbd>U</kbd> | Redo |
| <kbd>Alt+↑</kbd> / <kbd>Alt+↓</kbd> (or <kbd>Alt+k</kbd> / <kbd>Alt+j</kbd>) | Move line / selection up / down (Normal, Insert, Visual) |
| <kbd>Ctrl+/</kbd> | Toggle line comment (Normal, Insert, Visual — selection is kept) |
| <kbd>Tab</kbd> / <kbd>Shift+Tab</kbd> | Indent / Outdent selected lines (Visual mode) |
| <kbd>Ctrl+c</kbd> / <kbd>Ctrl+v</kbd> | Copy selection (or current line in Insert mode) / Paste from system clipboard |
| <kbd>j</kbd><kbd>k</kbd>, <kbd>k</kbd><kbd>j</kbd>, or <kbd>j</kbd><kbd>j</kbd> | Quick exit from Insert mode to Normal mode |
| <kbd>Ctrl+h/j/k/l</kbd> | Navigate between window splits |
| `<leader>sv` / `<leader>sh` / `<leader>se` / `<leader>sx` | Split vertically / horizontally / equalize splits / close split |

### Search & Navigation
| Keymap | Action |
| --- | --- |
| <kbd>:</kbd> | **Commandline Popup** (`noice.nvim`): Floating top-center command bar with live completions |
| `<leader>:` or `<leader>cp` | **Command Palette**: Fuzzy-search and run any Neovim command (VS Code `Ctrl+Shift+P` style) |
| `<leader>ch` | **Command History**: Search and re-run recent commands |
| <kbd>Ctrl+p</kbd> or <kbd>Space</kbd> <kbd>Space</kbd> | **Quick Open**: fuzzy search files across the entire folder / project |
| <kbd>Ctrl+f</kbd> or `<leader>fs` | Fuzzy search inline (current buffer) |
| <kbd>s</kbd> | **Flash Jump**: Jump anywhere on the screen in 2 keystrokes |
| `<leader>fg` or `<leader>/` | Live grep text across the whole project |
| `<leader>fb` | List and search open buffers |
| `<leader>fr` | Search recent files |

### Multi-Cursor & Multi-Line Editing (VS Code Style)
| Keymap | Action |
| --- | --- |
| Visual <kbd>I</kbd> | **Multi-line Insert**: Highlight lines and insert simultaneously at the beginning of all lines |
| Visual <kbd>A</kbd> | **Multi-line Append**: Highlight lines and append simultaneously at the end of all lines |
| Visual `<leader>m` | **Convert Selection**: Converts all selected lines into independent active cursors |
| <kbd>Ctrl+Alt+Down</kbd>, <kbd>Ctrl+Down</kbd> or `<leader>j` | Add a cursor on the line below |
| <kbd>Ctrl+Alt+Up</kbd>, <kbd>Ctrl+Up</kbd> or `<leader>k` | Add a cursor on the line above |
| <kbd>Ctrl+n</kbd> or <kbd>Alt+d</kbd> | **Match Next Word**: Add cursor at next occurrence of word under cursor (VS Code `Ctrl+D`) |
| `<leader>M` | Skip current match and jump to next occurrence |
| `<leader>A` | **Match All Occurrences**: Add cursors to all occurrences of word across file (VS Code `Ctrl+Shift+L`) |
| <kbd>Ctrl+Click</kbd> | **Mouse Multi-Cursor**: Click anywhere to place or remove a cursor |
| <kbd>Esc</kbd> | **Clear Cursors**: Exit multi-cursor mode and return to normal single cursor |

### Code Intelligence (LSP)
| Keymap | Action |
| --- | --- |
| <kbd>F12</kbd> or `gd` | Go to Definition (without a language server: Vim's local `gd`) |
| `gy` | Go to Type Definition |
| <kbd>Shift+F12</kbd> or `gr` | Find All References |
| <kbd>Ctrl+F12</kbd> or `gi` | Go to Implementation |
| <kbd>F2</kbd> or `<leader>rn` | Rename Symbol (F2 without a language server: rename the word everywhere in the file) |
| `<leader>ca` or <kbd>Ctrl+.</kbd> | Code Action (`Ctrl+.` works in terminals supporting CSI u / Kitty protocol) |
| <kbd>K</kbd> | Hover documentation |
| <kbd>Ctrl+Shift+Space</kbd> or Insert <kbd>Ctrl+k</kbd> | Signature Help (function parameter hints) |
| `[d` / `]d` | Previous / Next diagnostic (opens the diagnostic popup) |
| `<leader>d` | Line diagnostics popup |
| `<leader>ud` | Toggle diagnostics on/off for the current buffer |
| `<leader>uv` | Toggle inline diagnostic virtual text (errors only by default ↔ all severities) |
| `<leader>fo` / `<leader>cs` | Go to Symbol in file (Telescope) / Outline sidebar (Trouble) |
| `<leader>fw` | Go to Symbol in workspace (VS Code <kbd>Ctrl+T</kbd>) |
| `<leader>cl` | LSP References / Definitions panel (Trouble) |
| `<leader>ci` / `<leader>co` | Incoming / Outgoing Call Hierarchy |
| `<leader>cL` / `<leader>uc` | Run CodeLens / Toggle CodeLens |
| `<leader>uh` | Toggle inlay hints (inline types / parameter names; on by default where the server supports them — Lua, Go, TS/JS. Python's `pyright` does not send them) |
| `]]` / `[[` | Next / previous use of the symbol under the cursor (every use is highlighted automatically, like VS Code) |
| `<leader>cR` | Rename / move the current file and update the imports that point to it |

> Neovim 0.11's built-in `grr`/`grn`/`gra`/`gri`/`grt`/`grx` maps are removed so `gr` fires instantly.

### Code Folding
Syntax-aware folds (tree-sitter), all open when a file loads. A `▾` / `▸` marker next to the line number shows where a fold starts — click it to toggle.

| Keymap | Action |
| --- | --- |
| `za` | Toggle fold under cursor |
| `zc` / `zo` | Close / open fold |
| `zM` / `zR` | Fold / unfold everything |

### Debugging (VS Code Run & Debug)
`nvim-dap` + `nvim-dap-ui`. Python (debugpy), Go (delve), JavaScript/TypeScript on Node (vscode-js-debug), and C/C++/Rust (codelldb, installed on-demand) work out of the box. The debug panels (variables, watches, call stack, breakpoints, console) open when a session starts and close when it ends, and variable values are shown inline while stepping.

- **Adapters**: installed in the background through Mason the first time the debugger loads (first <kbd>F5</kbd> / <kbd>F9</kbd>); a notification confirms when each one is ready.
- **Launch configs**: <kbd>F5</kbd> offers the built-in configs per language (e.g. *Launch file*, *Debug test*, *Attach*). A project's `.vscode/launch.json` is read automatically, so existing VS Code configs work as-is.
- **Python**: the program runs with the project's interpreter (`$VIRTUAL_ENV`, `./venv` or `./.venv`), like VS Code's interpreter picker.
- **TypeScript**: *Launch current file* runs it with `node`, so plain `.ts` needs a Node version that runs TypeScript or a `launch.json` (e.g. using `tsx`).

| Keymap | Action |
| --- | --- |
| <kbd>F5</kbd> or `<leader>Dc` | Start / Continue |
| <kbd>Shift+F5</kbd> or `<leader>Dt` | Stop |
| <kbd>Ctrl+Shift+F5</kbd> or `<leader>Dr` | Restart |
| <kbd>F9</kbd> or `<leader>Db` | Toggle breakpoint |
| `<leader>DB` / `<leader>Dl` | Conditional breakpoint / Logpoint |
| <kbd>F10</kbd> or `<leader>Do` | Step over |
| <kbd>F11</kbd> or `<leader>Di` | Step into (Windows Terminal uses F11 for fullscreen — use `<leader>Di` or unbind it there) |
| <kbd>Shift+F11</kbd> or `<leader>DO` | Step out |
| `<leader>DC` | Run to cursor |
| `<leader>De` | Evaluate expression under cursor / selection |
| `<leader>Du` / `<leader>DR` | Toggle debug panels / debug console (REPL) |
| `<leader>DX` | Clear all breakpoints |

### Testing (VS Code Test Explorer)
`neotest` with pytest, `go test`, jest and vitest adapters. Results show as ✓/✗ in the gutter, and the test explorer opens in the left sidebar like VS Code's Testing view. The test framework itself (e.g. `pytest`, `jest`) must be installed in the project.

| Keymap | Action |
| --- | --- |
| `<leader>tr` | Run nearest test |
| `<leader>tf` / `<leader>ta` | Run tests in file / all tests |
| `<leader>tl` | Re-run last test |
| `<leader>td` | Debug nearest test (uses the debugger above) |
| `<leader>ts` | Toggle test explorer panel |
| `<leader>to` / `<leader>tO` | Show test output / toggle output panel |
| `<leader>tw` | Watch file (re-run on save) |
| `<leader>tS` | Stop running tests |
| `]T` / `[T` | Next / previous failed test |

### Find & Replace
| Keymap | Action |
| --- | --- |
| `<leader>sr` | **Project Find & Replace** (`grug-far`): VS Code-style find & replace with live diff |
| `<leader>sf` | **File Find & Replace** (`grug-far`): Find & replace within current file |
| `<leader>sw` | **Word Find & Replace** (`grug-far`): Find & replace word under cursor |
| `<leader>R` or `<leader>mr` | **Interactive Multi-Replace** (`muren`): Side-by-side regex buffer replace |

### Lateral Tree & Explorer
| Keymap | Action |
| --- | --- |
| `<leader>e` or <kbd>Ctrl+b</kbd> | Toggle lateral file tree |
| `<leader>o` | Reveal current file in file tree |
| <kbd>F2</kbd> (in the tree) | Rename file / folder under the cursor (same as `r`, like the VS Code explorer) |

Renaming (<kbd>F2</kbd> / `r`) or moving (`x` cut + `p` paste) a file in the tree updates the imports that point to it, and the moved file's own relative imports, through the language server, then saves the changed files — like VS Code. Works where the server supports it (TypeScript/JavaScript; others vary).

### Tools & Programming
| Keymap | Action |
| --- | --- |
| `<leader>;` or `<leader>a` | **Toggle Dashboard**: Open startup dashboard from any file (press again to return) |
| `:Dashboard` or `:Alpha` | Command to open startup dashboard |
| <kbd>Ctrl+\</kbd> or `<leader>tt` | **Floating Terminal**: Quick popup terminal (stand-in for VS Code <kbd>Ctrl+`</kbd>, which most terminals can't send). <kbd>Esc</kbd><kbd>Esc</kbd> inside it enters Normal mode |
| `<leader>pj` | **Pretty JSON**: Formats JSON buffer with `jq` / Python / LSP |
| `<leader>cf` or `<leader>fm` | Format document (via `conform.nvim` / LSP) |
| `<leader>uf` | Toggle format-on-save |
| `<leader>gg` or `<leader>lg` | Open **LazyGit** floating window |
| `]t` / `[t` | Next / Previous **TODO / FIX / NOTE** comment |
| `<leader>st` | Search all project **TODOs** with Telescope |
| `<leader>xt` | List all project **TODOs** in Trouble panel |
| `[x` | Jump up to enclosing function / class context (**Sticky Scroll**) |
| `<leader>ut` | Toggle Sticky Scroll header on/off |
| `<leader>mm` or `<leader>um` | **Toggle Minimap**: Show/hide right-side code minimap (`:MinimapToggle`) |
| `<leader>mf` | **Focus Minimap**: Browse inside the preview bar (<kbd>Enter</kbd> to jump, <kbd>Esc</kbd> to return) |
| `<leader>qs` / `<leader>qd` | **Restore Session** for current folder / **Don't Save** current session |
| `<leader>ql` | **Restore Last Session** |
| `<leader>p` or `<leader>P` | **Paste image** from clipboard (Markdown / text buffers only; auto-saved to `assets/images/`) |
| `<leader>mp` | Toggle Markdown browser preview |
| `<leader>xx` / `<leader>xX` | Toggle Trouble workspace diagnostics / buffer diagnostics |
| `[b` / `]b` | Previous / Next buffer tab |
| `<leader>1`..`<leader>9` | Jump directly to buffer tab 1-9 |
| `<leader>bd` | Close current buffer (keeps the window layout) |

### AI (OpenCode Go)
First time: run `:AI setup` (see [AI setup](#-ai-setup-opencode-go)).

| Keymap | Action |
| --- | --- |
| `:AI` | **AI menu**: setup, status & usage, **pick models**, test, toggle, chat, remove key (also `:AI <name>`, e.g. `:AI status`) |
| <kbd>Tab</kbd> | **Accept AI suggestion** (grey ghost text). The completion menu still wins when it's open |
| <kbd>Alt+l</kbd> / <kbd>Alt+w</kbd> | Accept just the next **line** / **word** of the suggestion |
| <kbd>Alt+.</kbd> / <kbd>Alt+,</kbd> | Next / previous suggestion (also asks for one manually) |
| <kbd>Alt+e</kbd> | Dismiss the suggestion |
| `<leader>it` | Toggle AI autocomplete on/off in every buffer |
| `<leader>ic` | Toggle the **AI chat** panel: the conversation on top (blue bar = you, purple bar = AI, title and model in the window bar) and your **input box** below it, ready to type. The file you opened it from is **attached automatically** (listed under *Context* at the top of the input box; delete that line to drop it), so "improve this script" means that file. Kept in sync as you edit. Secrets-looking files and files over 300 KB are never attached |
| `<leader>in` | New AI chat |
| `<leader>ii` | **Inline AI**: describe code to generate at the cursor, or (Visual) how to rewrite the selection |
| `<leader>is` | (Visual) Add the selection to the AI chat |
| `<leader>ia` | AI actions palette (explain, fix, write tests, …) |
| Right-click on a selection | **AI: Ask about selection** (adds it to the chat, then type your question), **Explain**, **Fix**, **Edit selection…** (inline rewrite). Only shown when text is selected |
| <kbd>Enter</kbd> (in chat / inline box) | **Send the prompt**, in Insert or Normal mode (<kbd>Ctrl+S</kbd> works too). New line: <kbd>Shift+Enter</kbd> (kitty), <kbd>Alt+Enter</kbd> or <kbd>Ctrl+J</kbd>. If a completion menu is open, <kbd>Enter</kbd> picks the item first |
| `ga` (in chat) | Switch model; `?` lists every chat key; `q` stops a reply; `[[` / `]]` jump between messages; <kbd>Alt+j</kbd> / <kbd>Alt+k</kbd> scroll the conversation from the input box |
| `g1` / `g2` / `g3` (in chat) | When the AI wants to read or edit a file, the chat **waits for you**: `g1` always allow (this chat), `g2` allow once, `g3` reject, `gv` view details. Edits show a diff first. The status bar above the input box turns orange (*Waiting for your approval*), and you get a notification if the chat is hidden. File tools are on in every chat; add `@{agent}` to a message to also let it run shell commands |

### Git & Code Signs
| Keymap | Action |
| --- | --- |
| `<leader>go` or `:GitBrowse` | **Open in Git Web**: Opens current file/line (or Visual selection) on GitHub/GitLab |
| `<leader>gy` or `:GitCopyUrl` | **Copy Git Web URL**: Copies the web link to clipboard with line numbers |
| `:GBrowse` | Alias for `:GitBrowse` |
| `<leader>gg` or `<leader>lg` | Open **LazyGit** floating window |
| `]c` / `[c` | Jump to next / previous Git hunk |
| `<leader>hp` | Preview Git hunk diff inline |
| `<leader>hs` / `<leader>hr` | Stage / Reset Git hunk |
| `<leader>hd` | Diff current buffer (`gitsigns diffthis`) |
| `<leader>gb` | Toggle Git line blame |
| `<leader>gs` / `<leader>gB` / `<leader>gc` | Telescope Git status / branches / commits |
| `<leader>gd` | Toggle **Diff View**: side-by-side diff of all changes (`diffview.nvim`; also a 3-way merge view during merges) |
| `<leader>gf` / `<leader>gF` | **File history** of current file / whole repo |
| `co` / `ct` / `cb` / `c0` | **Merge conflict**: accept Current / Incoming / Both / None (only in files with conflict markers; Neovim must be opened at the repo root) |
| `]n` / `[n` | Next / previous merge conflict |

### ⚠️ Terminal & Keyboard Notes
A terminal can't send every key combination VS Code uses. What to know:

- **Ctrl+Shift+letter** (e.g. <kbd>Ctrl+Shift+F</kbd>, <kbd>Ctrl+Shift+O</kbd>) arrives as plain <kbd>Ctrl+letter</kbd>, so those shortcuts live on `<leader>` keys instead (see the tables above).
- **Ctrl+Alt+arrow** may arrive as plain <kbd>Ctrl+arrow</kbd> (common with layouts where Ctrl+Alt acts as AltGr, e.g. German). That's why <kbd>Ctrl+↑/↓</kbd> also adds cursors instead of scrolling like VS Code.
- **F11** toggles fullscreen in Windows Terminal, so "Step Into" needs `<leader>Di` there (or unbind F11 in Windows Terminal settings).
- **Shifted function keys** often arrive as <kbd>F13</kbd>–<kbd>F24</kbd> (e.g. <kbd>Shift+F5</kbd> = `<F17>`, <kbd>Shift+F11</kbd> = `<F23>`, <kbd>Shift+F12</kbd> = `<F24>`); both forms are mapped.
- **Ctrl+`** can't be sent by most terminals; the floating terminal is on <kbd>Ctrl+\</kbd>.
- **Check what your terminal sends**: run `:lua print(vim.fn.keytrans(vim.fn.getcharstr()))` and press the key. `<C-M-Down>` means Ctrl+Alt arrived; `<C-Down>` means Alt was dropped.
- **F2 / F12 without a language server**: F2 renames the word everywhere in the current file and F12 uses Vim's local `gd`. With a server attached they use the LSP. A server that is still auto-installing (first open of a new language) isn't attached yet.
- **Merge-conflict keys** only appear when Neovim's working directory is the repository root (open the project with `nvim .`).

---

## 📦 Installed Features
- **Dashboard**: `alpha-nvim` (sleek minimalist startup dashboard with quick shortcuts)
- **Theme**: Cyberdream (transparent background, terminal colors, italic comments)
- **Statusline**: `lualine.nvim` (modern rounded capsule/pill separators ``/``)
- **Command Palette & Cmdline**: `noice.nvim` (floating top-center popup for `:` and `/`, matching VS Code)
- **Breadcrumbs**: `lualine.nvim` winbar + `nvim-navic` (shows file and code hierarchy)
- **Floating Dialogs**: `snacks.nvim` input + picker (rounded popups for rename, code actions, and selections; also powers layout-preserving buffer close)
- **Toast Notifications**: `nvim-notify` (smooth animated notifications)
- **Navigation**: `flash.nvim` (<kbd>s</kbd> jump) + `better-escape.nvim` (<kbd>jk</kbd> exit)
- **Fluid Cursor**: `smear-cursor.nvim` (smooth cursor animations between lines and windows)
- **File Explorer**: `nvim-tree` with Devicons & Git indicators
- **Fuzzy Finder**: `telescope.nvim`
- **Find & Replace**: `MagicDuck/grug-far.nvim` (project-wide find & replace with live diff) + `AckslD/muren.nvim` (interactive multi-line regex replace)
- **Multi-Cursor**: `jake-stewart/multicursor.nvim` (VS Code-style multi-line editing, matching words, vertical cursors)
- **LSP**: On-demand auto-installer and launcher per filetype (Python, TS/JS, Go, Lua, Bash, HTML/CSS, JSON, YAML, Docker, Terraform, C/C++, Rust, SQL) + CodeLens + Call Hierarchy
- **Linting**: `nvim-lint` (runs the first installed linter per filetype — e.g. `ruff` before `flake8`, `eslint_d` before `eslint` incl. `node_modules/.bin` — on open, save, and buffer enter, with on-demand Mason install)
- **Formatting**: `conform.nvim` (format-on-save with `<leader>uf` toggle, on-demand Mason install + Pretty JSON)
- **Syntax Highlighting**: `nvim-treesitter` (pinned to modern `main` branch for Neovim 0.12+)
- **Autocompletion**: `nvim-cmp` (LSP, path autocomplete, snippets, buffer). First suggestion is pre-selected; <kbd>Enter</kbd> / <kbd>Tab</kbd> accept it, like VS Code
- **AI**: `minuet-ai.nvim` (Copilot-style ghost-text autocomplete) + `codecompanion.nvim` (chat, inline code generation, agent tools), both on the OpenCode Go subscription (`lua/plugins/ai.lua`)
- **Git**: `gitsigns.nvim`, `lazygit.nvim`, `vim-fugitive`, `diffview.nvim` (side-by-side diff & history), `git-conflict.nvim` (accept current / incoming / both)
- **Debugger**: `nvim-dap` + `nvim-dap-ui` + `nvim-dap-virtual-text` (inline variable values), `nvim-dap-python`, `nvim-dap-go`, vscode-js-debug
- **Test Runner**: `neotest` + `neotest-python`, `neotest-golang`, `neotest-jest`, `neotest-vitest`
- **Folding**: native tree-sitter folds with a VS Code-style ▾/▸ gutter (`lua/config/statuscolumn.lua`)
- **Inlay Hints**: native LSP inlay hints, on by default (`<leader>uh` toggles)
- **Symbol Highlight**: `snacks.nvim` words (every use of the symbol under the cursor is highlighted; `]]` / `[[` jump between them)
- **File Rename with Imports**: tree renames / moves and `<leader>cR` update the imports through the language server (`lua/config/lsp_rename.lua`)
- **Large Files**: `snacks.nvim` bigfile (files over 1.5 MB or minified open as plain text — no tree-sitter, LSP, folding, colorizer or minimap — so Neovim stays responsive)
- **CSV Support**: `rainbow_csv.nvim` (colored columns & column alignment) + a table viewer (`:CsvTable` or `<leader>vt`, `lua/config/csv_table.lua`): aligned columns, pinned header, `<CR>` full cell, `s` sort, `<Tab>` next column, `q` back, `?` shows all keys
- **Markdown**: `render-markdown.nvim` (rich inline rendering) + `markdown-preview.nvim` + `img-clip.nvim`
- **Tabs**: `bufferline.nvim` (VS Code style top tabs)
- **Terminal**: Native Floating Terminal popup (<kbd>Ctrl+\</kbd> or `<leader>tt`)
- **TODOs**: `folke/todo-comments.nvim` (highlight, jump `]t`/`[t`, and search project TODOs)
- **Sticky Scroll**: `nvim-treesitter/nvim-treesitter-context` (VS Code-style pinned function/class headers on scroll)
- **Minimap**: `nvim-mini/mini.map` (lateral preview bar on the right side with live scrollbar, diagnostics, and git indicators)
- **Muted Scope & Delimiters**: `HiPhish/rainbow-delimiters.nvim` + `snacks.nvim` indent (subtle dark grey indent lines; the block around the cursor gets a soft, muted line coloured by nesting level, and the enclosing function keeps its line too). Like VS Code's active indent guide, the block comes from indentation, so it works the same in every language and in files without a tree-sitter parser; the function line uses tree-sitter (`lua/config/function_scope.lua`).
- **Session Manager**: `folke/persistence.nvim` (saves and restores open tabs and buffers)
- **Auto-Tags**: `windwp/nvim-ts-autotag` (auto-close & auto-rename HTML/JSX/XML tags)
- **Editor Ergonomics**: `nvim-autopairs`, `Comment.nvim`, `nvim-surround`, `colorizer`, `rainbow-delimiters`, `which-key`

---

## 🚀 Installation
Run the installer from the **repository root** (not from `dotfiles/nvim`):
```bash
cd ~/GIT-REPOS/workstation
./install.sh nvim        # or ./install.sh and pick "4) Neovim"
```

It symlinks `~/.config/nvim` → `dotfiles/nvim`, installs the tree-sitter CLI, bootstraps `lazy.nvim` and runs `Lazy! restore`, which checks every plugin out to the commit pinned in `lazy-lock.json`.

> **This installs and restores; it does not update.** Re-running it brings plugins back to the lockfile and won't pull anything newer. To update, see [Updating](#-updating) below.
>
> ⚠️ The installer also deletes `~/.cache/nvim` and `~/.local/state/nvim`, which holds saved sessions (`persistence.nvim`), undo history and shada. Don't re-run it just to refresh plugins.

### 🤖 AI setup (OpenCode Go)
The AI features use an [OpenCode Go](https://opencode.ai/docs/go/) subscription. The API key is **never stored in this repo**. Create a key in the OpenCode console, then inside Neovim:

```vim
:AI setup
```

Paste the key (it shows as `****`). Neovim checks it with OpenCode first, and only saves it if it's valid, to `~/.config/opencode-go/api_key` (outside the repo, permissions `600`). It works right away; no restart. `:AI test` then sends one tiny request to each model to confirm everything answers.

| Command | What it does |
| --- | --- |
| `:AI` | Menu with all of the below |
| `:AI setup` | Add or replace the key |
| `:AI status` | Where the key comes from, models, whether autocomplete is on here, and your 5-hour / weekly / monthly usage |
| `:AI model` | Pick the **autocomplete** model and the **chat & inline** model from the live OpenCode Go list (fast models first). Saved to `~/.config/opencode-go/settings.json`, applied immediately, then tested. Direct form: `:AI model autocomplete deepseek-v4.1-flash`, `:AI model chat glm-5.4` |
| `:AI test` | One tiny request per model, with response times |
| `:AI toggle` | Autocomplete on/off everywhere (same as `<leader>it`) |
| `:AI chat` | Open / close the chat panel |
| `:AI remove` | Delete the saved key |

Prefer a shell variable? Export `OPENCODE_API_KEY` instead; it wins over the saved file.

- **Models**: by default autocomplete uses `deepseek-v4.1-flash` with thinking off (about 1–1.4 s per suggestion; `deepseek-v4.1-flash-fast` is about 0.6 s but has a smaller usage allowance) and so do chat / inline. Change them with `:AI model`; `:AI test` shows how fast each one answers. Inside an open chat, `ga` switches model for that chat only.
- **Privacy**: autocomplete sends the code around the cursor to OpenCode Go. It never runs in `.env`, `*.pem`, `*.key`, `id_*`, `.netrc`, `.npmrc`, files with `secret` or `credential` in the name, or anything under `~/.ssh`, `~/.gnupg`, `~/.aws`, `~/.kube`. The chat only sees what you share with it.
- **Usage**: autocomplete and chat share the subscription's 5-hour / weekly / monthly allowance. `<leader>it` pauses autocomplete.
- **Feedback while the AI works** (`lua/config/ai_ui.lua`): the status bar between the conversation and the input box shows what it's doing and for how long (*Thinking… 3s*, *Writing…*, *Reading a file…*, *Waiting for your approval*), then *✓ Replied in 12s*. A spinner also follows the end of the reply, sits on the line being changed during `<leader>ii`, and shows in the statusline (so you see it with the chat closed). A notification tells you when a reply finishes or needs approval while the chat is out of sight. You can type your next message while one is streaming; it's sent when the reply finishes.

---

## 🔄 Updating
`~/.config/nvim` is a symlink to `dotfiles/nvim`, so updates rewrite the tracked `lazy-lock.json` directly. Each layer is updated separately:

| What | How |
| --- | --- |
| **Preview plugin updates** | `:Lazy check` (fetches and lists new commits, applies nothing) · `:Lazy log` (changelog) |
| **Plugins** (incl. `lazy.nvim` itself) | `:Lazy update` (all) or `:Lazy update <name>` · headless: `nvim --headless "+Lazy! update" +qa` |
| **Tree-sitter parsers** | Rebuilt automatically when `nvim-treesitter` updates (`build = ":TSUpdate"`); run `:TSUpdate` yourself after a Neovim upgrade |
| **LSP servers, linters, formatters, debug adapters** | `:Mason`, then `U` to update all (these are **not** tracked by `lazy-lock.json`) |
| **Neovim itself** | `brew upgrade neovim` |

Workflow:
```bash
# 1. In Neovim: :Lazy update   — then use it for a while
# 2. Review what moved
git diff dotfiles/nvim/lazy-lock.json
# 3a. Keep it
git add dotfiles/nvim/lazy-lock.json && git commit -m "chore(nvim): update plugins"
# 3b. Or roll back
git checkout -- dotfiles/nvim/lazy-lock.json && nvim --headless "+Lazy! restore" +qa
```

**Other machines**: just `git pull` and open Neovim. On startup, `lua/config/lock_sync.lua` compares each installed plugin's commit with `lazy-lock.json`; if any differ it runs `:Lazy restore` in the background (build hooks such as `:TSUpdate` included) and asks you to restart Neovim. Never run `:Lazy update` there, which would move past the tested pins. Disable the check with `vim.g.lock_sync = false`. Mason tools aren't in the lockfile: update them per machine with `:Mason` → `U`.

---

## 🔒 Security & Deterministic Lockfile (`lazy-lock.json`)

To prevent supply-chain attacks, regressions, or breaking changes from upstream plugin repositories, this distribution uses a **cryptographic lockfile** (`dotfiles/nvim/lazy-lock.json`).

- **Immutable Commit SHAs**: Every single plugin is pinned to an audited git commit hash.
- **Zero Surprise Updates**: Background update checks and automatic fetching are completely disabled (`checker.enabled = false`).
- **Safe Re-installation**: Running `./install.sh nvim` (from the repo root) executes `+Lazy! restore`, ensuring that every plugin is checked out to the exact commit pinned in `lazy-lock.json`.

---

## 🛠️ Future Maintenance Workflow

- **Deliberately updating plugins**: see [Updating](#-updating) above.

- **Rolling back or restoring state**:
  If a test or manual change breaks your setup, instantly revert all plugins back to the locked commit SHAs:
  ```bash
  nvim --headless "+Lazy! restore" +qa
  ```

- **Adding a new plugin**:
  1. Add its specification to a file in `dotfiles/nvim/lua/plugins/`.
  2. Open Neovim; `lazy.nvim` will automatically install it and record its exact commit SHA into `lazy-lock.json`.
  3. Backup the new plugin to your GitHub organization:
     ```bash
     python3 dotfiles/nvim/scripts/fork_plugins.py
     ```
  4. Stage and commit your lua spec, `lazy-lock.json`, and any configuration updates.

  > The IDE features (debugger, test runner, diff view, merge conflicts) added 13 plugins: `nvim-dap`, `nvim-dap-ui`, `nvim-dap-virtual-text`, `nvim-dap-python`, `nvim-dap-go`, `nvim-nio`, `neotest`, `neotest-python`, `neotest-golang`, `neotest-jest`, `neotest-vitest`, `diffview.nvim`, `git-conflict.nvim`. Run the fork script once to back them up.

- **Syncing / Forking All Plugins to Backup Org**:
  Use the built-in backup script to automatically fork any new plugins to [rtm0x00](https://github.com/rtm0x00):
  ```bash
  # Check status without making changes
  python3 dotfiles/nvim/scripts/fork_plugins.py --dry-run

  # Fork any newly added plugins (all branches included)
  python3 dotfiles/nvim/scripts/fork_plugins.py
  ```

- **Auditing installed plugins**:
  Open `dotfiles/nvim/lazy-lock.json` to inspect every pinned commit SHA and branch.

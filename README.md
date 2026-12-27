# workstation

`My full desktop environment.`

![workstation](assets/setup.png)

This is not a typical dotfiles repo: it is my whole workflow (OS setup, window manager, shell, editor, tooling) in one place, kept public in case it is useful to others.

## Supported systems

| System                  | Desktop              | Profile    |
| ----------------------- | -------------------- | ---------- |
| openSUSE Tumbleweed     | MangoWM + QuickShell | `desktop`  |
| Debian 13               | MangoWM + QuickShell | `desktop`  |
| WSL (Debian / openSUSE) | none (CLI only)      | `wsl`      |
| macOS                   | none                 | `macos`    |

## Install

```bash
git clone https://github.com/renantmagalhaes/workstation.git ~/GIT-REPOS/workstation
cd ~/GIT-REPOS/workstation
./install.sh
```

Option 1 detects the system and runs its profile. Everything else can be run on its own:

```bash
./install.sh --list            # profiles and modules, with a one-line description each
./install.sh mangowm           # one module
./install.sh tmux zsh kitty    # several, in order
./install.sh desktop           # a whole profile
```

Run it as your user (not root); modules call `sudo` where needed. Every module can be re-run.

Runs unattended: nothing waits for the keyboard (apt/debconf, the Nix and Homebrew installers and the VS Code repo question are all answered up front). `sudo` asks for your password once at the start and is kept alive for the rest of the run; with passwordless sudo it doesn't ask at all. To pick up after a failure, re-run just the failed module and the ones after it, e.g. `./install.sh mangowm keyd nvim`.

## How it is organised

```
install.sh        menu / command line entry point
profiles/         ordered lists of modules: desktop.sh, wsl.sh, macos.sh
modules/          one installer per thing (base, docker, nix, mangowm, zsh, ...)
packages/         the package lists the modules install, one file per group
  opensuse/  debian/  nix/  brew/  flatpak/
lib/common.sh     shared helpers: distro detection, pkg_install_group, link_config, ...
lib/build.sh      source builds (wlroots, scenefx, mango, quickshell)
dotfiles/         the configs, linked into $HOME by the modules
tests/            package-name, lint and smoke checks (docker)
utils/            optional extras and hardware-specific helpers
docs/             notes for specific setups (Debian + NVIDIA, Windows, macOS)
```

- **A module does one thing** and only that. When it needs something another module provides, it stops and says which module to run (`require_cmd nix nix`), instead of installing it itself.
- **Package names live only in `packages/`.** To add or remove a package, edit the list; the module doesn't change. A list can declare the zypper repo it needs with an `@repo ALIAS URL` line.
- **Profiles are just module lists**, so the full setup and `./install.sh <module>` run exactly the same code.

### Where each config goes

| `dotfiles/`  | Linked to                             | Module        |
| ------------ | ------------------------------------- | ------------- |
| `mangowm/`   | `~/.config/mango`                     | `mangowm`     |
| `nvim/`      | `~/.config/nvim`                      | `nvim`        |
| `zsh/`       | `~/.zshenv` (if absent), `~/.zshrc`, `~/.zsh`, `~/.config/omp`, `~/.config/lsd` | `zsh` |
| `tmux/`      | `~/.tmux.conf(.local)`                | `tmux`        |
| `kitty/`     | `~/.config/kitty`                     | `kitty`       |
| `fastfetch/`, `btop/`, `fd/` | `~/.config/...`       | `cli-configs` |

`install.sh` also links `~/.dotfiles` to `dotfiles/`; the MangoWM config refers to its scripts through that path.

### Zsh

The optional `~/.zshenv` link skips the distribution's early `compinit` in interactive shells.
`~/.zshrc` sets paths and program defaults, loads Oh My Zsh, then applies local functions,
completion styles and aliases. The prompt and zoxide are ready before the first command.
Autosuggestions and syntax highlighting load when the line editor is idle.

#### Preview the prompt and lsd together

Run `./dotfiles/zsh/theme-preview` from the checkout, or `zsh-themes` in a new shell
with these dotfiles installed. Use **← / →** to change palettes and **↑ / ↓** to change
the listing. **Enter** opens a nested Zsh in your current directory using the installed
dotfiles. Try `ll`, `tree --depth 1` or `false`. Run `exit` to return to the gallery
and press **q** to quit. Use `zsh-themes --list` for a quick color comparison or
`zsh-themes --all` to print the pages together. Swatches show the connector,
accent, folder, branch, staged changes, modified files and errors, in that order.
Jump directly to a palette with `zsh-themes tokyo-night-storm` or
`./dotfiles/zsh/theme-preview dracula`.

[Browse the palettes and shared lsd layouts](dotfiles/zsh/themes/README.md).
Each gallery theme has its own directory under `dotfiles/zsh/themes/`.
New shells use Dracula with the `full` listing. To try another combination, run
`WORKSTATION_OMP_THEME=lagoon WORKSTATION_LSD_STYLE=compact zsh`.
Both `lagoon` and `lagoon.yaml` select the same theme. To keep it, change the defaults
in [zshrc](dotfiles/zsh/zshrc) or export both variables before Zsh loads `~/.zshrc`.

The gallery themes share Eldritch's two-line layout. Below 80 columns the prompt hides
the parent path and Node version. Below 60 it also hides Git. Git state is live.
Node versions are cached by folder for 30 seconds.

The installer links `~/.config/omp` to [standalone prompts](dotfiles/zsh/themes/zzz-extras/).
For example, run `WORKSTATION_OMP_THEME=oh-my-posh-minimal.yaml zsh`.

#### Directory navigation

With fzf, fd and zoxide installed, `cd` opens the directory picker. Use `cd .` for parents,
`cd -` for recent directories and Ctrl+F in the picker to search under home.
Opening the main picker removes missing paths from `~/.local/share/zsh/cd_scores.db` and
zoxide. A disconnected mount can also look like a missing path.
Use `builtin cd` for native Zsh navigation and `command cat` for the system concatenation tool.

Run `zsh -f tests/zsh.zsh` with bat, fd, fzf, git and zoxide installed to test the shell in a temporary home.

## Tests

Before pushing a change to the installers or package lists:

```bash
tests/lint.sh             # bash -n + shellcheck
tests/check-packages.sh   # every packages/<distro>/*.txt resolves (dry-run in openSUSE and Debian containers)
tests/smoke.sh            # install.sh + lib + a few modules really run, as a sudo user, in containers
tests/unattended.sh       # real modules run in a terminal nobody types into; fails on any prompt
```

All but the first need docker; nothing is installed on the host. `tests/unattended.sh` takes module names (`tests/unattended.sh nix brew`) and downloads a lot with its default set.

## MangoWM

[MangoWM](https://github.com/mangowm/mango) is built from source by the `mangowm` module, together with wlroots, scenefx and, on Debian, QuickShell. The bar, launcher, overview, lock screen and menu are QuickShell configs in `dotfiles/mangowm/quickshell-*`. Update it later with `./install.sh mangowm-update`, from a TTY and not from inside the session.

On Debian with NVIDIA hybrid graphics, see [docs/debian-nvidia](docs/debian-nvidia/README.md).

### Menu

![menu](assets/mangowm-menu-202601.png)

### Workflow

![terminal-and-file-manager](assets/mangowm-terminal-fileManager-202601.png)

![tiling](assets/mangowm-tilling-202601.png)

### NeoVim

![nvim](assets/mangowm-nvim-202601.png)

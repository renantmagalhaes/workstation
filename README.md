# workstation

`My full desktop environment.`

![workstation](assets/setup.png)

This is not a typical dotfiles repo: it is my whole workflow (OS setup, window manager, shell, editor, tooling) in one place, kept public in case it is useful to others.

## Supported systems

| System                | Desktop              | Script run by `install.sh` option 1 |
| --------------------- | -------------------- | ----------------------------------- |
| openSUSE Tumbleweed   | MangoWM + QuickShell | `OperatingSystem/2-opensuse-system.sh` |
| Debian 13             | MangoWM + QuickShell | `OperatingSystem/0-debian-system.sh`   |
| WSL (Debian / openSUSE) | none (CLI only)    | `OperatingSystem/wsl-deb.sh` / `wsl-zypper.sh` |
| macOS                 | none                 | `OperatingSystem/macos.sh`             |

The OS is detected automatically by `utils/os-selector/os-selector.sh`.

## Install

```bash
git clone https://github.com/renantmagalhaes/workstation.git ~/GIT-REPOS/workstation
cd ~/GIT-REPOS/workstation
./install.sh
```

Use `install.sh` (do not run the other scripts directly, some depend on state set up by the previous ones). It also creates the `~/.dotfiles` symlink that every config below relies on.

## Repository layout

| Path               | What it is |
| ------------------ | ---------- |
| `install.sh`       | Entry point: menu for the full setup or individual pieces |
| `OperatingSystem/` | Per-OS full-setup scripts (packages, repos, Docker, KVM, ...) and Nix package lists |
| `scripts/`         | Single-purpose installers (tmux, zsh, kitty, neovim, fonts, keyd, MangoWM build/update, ...) |
| `DevSecTools/`     | Dev, DevOps and security tool installers |
| `dotfiles/`        | The configs, linked into `$HOME` by the scripts above (see below) |
| `utils/`           | Optional extras and hardware-specific helpers |
| `docs/`            | Notes for specific setups (Debian + NVIDIA, Windows, macOS) |
| `DockerFiles/`     | Containerised Neovim |

### `dotfiles/`

| Folder      | Linked to                      | Installed by |
| ----------- | ------------------------------ | ------------ |
| `mangowm/`  | `~/.config/mango`              | `scripts/mangowm.sh` |
| `nvim/`     | `~/.config/nvim`               | `scripts/vim.sh` |
| `zsh/`      | `~/.zshrc`, `~/.zsh`, `~/.config/omp` | `scripts/zsh.sh` |
| `tmux/`     | `~/.tmux.conf(.local)`         | `scripts/tmux.sh` |
| `kitty/`    | `~/.config/kitty`              | `scripts/kitty.sh` |
| `fastfetch/`, `btop/`, `fd/` | `~/.config/...` | OS scripts / `scripts/btop.sh`, `scripts/fd-ignore.sh` |

Scripts inside the MangoWM config refer to `~/.dotfiles/mangowm/...`, which is why the `~/.dotfiles` symlink must exist.

## MangoWM

[MangoWM](https://github.com/mangowm/mango) is built from source by `scripts/mangowm.sh` (together with wlroots, scenefx and, on Debian, QuickShell). The bar, launcher, overview, lock screen and menu are QuickShell configs in `dotfiles/mangowm/quickshell-*`. Update it later with install option 32, from a TTY and not from inside the session.

On Debian with NVIDIA hybrid graphics, see [docs/debian-nvidia](docs/debian-nvidia/README.md).

### Menu

![menu](assets/mangowm-menu-202601.png)

### Workflow

![terminal-and-file-manager](assets/mangowm-terminal-fileManager-202601.png)

![tiling](assets/mangowm-tilling-202601.png)

### NeoVim

![nvim](assets/mangowm-nvim-202601.png)

# RTM

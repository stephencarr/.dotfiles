# .dotfiles

One command sets up a macOS or Linux machine for full-stack work with coding agents:
zsh, git, tmux, vim, Claude Code, and toolchains for React/TypeScript, Python, Ruby and Rust.

## Install

```sh
curl -fsSL https://raw.githubusercontent.com/stephencarr/.dotfiles/master/bootstrap.sh | bash
```

This clones the repo to `~/.dotfiles` and runs `install.sh`. If you already have the repo:

```sh
~/.dotfiles/install.sh
```

The installer is safe to re-run. It may ask for your sudo password (system packages), your
git name and email (if not set), and your password for `chsh`. To skip the prompts, set
`GIT_NAME` and `GIT_EMAIL` first. Afterwards:

```sh
exec zsh -l       # load the new shell
claude            # sign in to Claude Code
gh auth login     # then: gh auth setup-git
```

## What you get

| Area | Tools |
| --- | --- |
| Languages | Node LTS, Python, Ruby via [mise](https://mise.jdx.dev); Rust stable via rustup (clippy, rustfmt, rust-analyzer) |
| JS / Python | pnpm, bun, uv, ruff |
| Agents | Claude Code, `gh`, `rg`, `fd`, `ast-grep`, `jq`, `yq`, `just`, `watchexec` |
| Shell | zsh with starship, fzf, zoxide, direnv, autosuggestions, syntax highlighting |
| Git | lazygit, delta, modern defaults (`main`, zdiff3, rerere, histogram diffs) |
| macOS extras | Homebrew, build libraries for native gems, Ghostty, JetBrains Mono Nerd Font |

Tools and PATH also work in non-interactive shells, so coding agents and scripts see the
same `node`, `python`, `ruby` and `cargo` that you do. Standard commands (`ls`, `cat`,
`grep`, `find`) are left unaliased, so pasted and agent-run commands behave as expected.

## Layout

| Repo file | Linked to | Notes |
| --- | --- | --- |
| `zsh/zshenv`, `zsh/zprofile` | `~/.zshenv`, `~/.zprofile` | Load `shell/env.sh` (PATH, XDG, EDITOR) for every shell |
| `zsh/zshrc`, `zsh/aliases.zsh` | `~/.zshrc` | Interactive shell only |
| `git/config`, `git/ignore` | `~/.config/git/` | Identity lives in `~/.gitconfig`, not here |
| `mise/config.toml` | `~/.config/mise/config.toml` | Global tool versions; `mise use -g` edits it |
| `claude/CLAUDE.md` | `~/.claude/CLAUDE.md` | Personal instructions for Claude Code in every project |
| `tmux/tmux.conf` | `~/.tmux.conf` | Prefix `Ctrl-s`; `v`/`s` split, `r` reload |
| `vim/vimrc` | `~/.vimrc` | vim-plug, fzf (`Ctrl-p` files, `Ctrl-f` ripgrep), fugitive, gruvbox |
| `starship/starship.toml` | `~/.config/starship.toml` | Prompt |
| `Brewfile` | | macOS only: system libraries, apps, fonts |
| `ssh/config` | `~/.ssh/config` | Opt-in only: `./install.sh ssh` |

If a file already exists where a link goes, it is moved to `~/.dotfiles_backup/<timestamp>/`.

## Customizing

- **Per machine (not tracked):** `~/.zshrc.local` for shell settings, `~/.config/shell/local.sh` for env
  vars and PATH (loaded by every shell), `~/.gitconfig` for git identity and overrides.
- **Add a global tool:** `mise use -g <tool>@latest`. This writes to `mise/config.toml`; commit it.
- **Pin a version for a project:** `mise use node@22` in the project. `.nvmrc`, `.ruby-version` and
  `.python-version` files are also honored.
- **Add a config file:** put it in the repo and add a line to `LINKS` in `lib.sh`.

## Running parts of the install

```sh
./install.sh --help             # list steps
./install.sh link shell         # just these steps
./install.sh --skip system      # everything except OS packages (no sudo needed)
./uninstall.sh                  # remove links and shell hooks; tools stay installed
```

Steps: `system`, `link`, `shell`, `git`, `tools`, `rust`, `claude`, `editor`, plus opt-in `ssh`.
If a step fails, the others still run, and the summary shows what to re-run.

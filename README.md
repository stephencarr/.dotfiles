# .dotfiles

One command sets up a macOS or Linux machine for full-stack work alongside coding agents:
zsh, git, tmux and vim configs, Claude Code, and toolchains for React/TypeScript, Python, Ruby
and Rust.

```sh
curl -fsSL https://raw.githubusercontent.com/stephencarr/.dotfiles/master/bootstrap.sh | bash
```

## Contents

- [What you get](#what-you-get)
- [Install](#install)
- [What the installer changes](#what-the-installer-changes)
- [Daily use](#daily-use)
- [Customizing](#customizing)
- [Updating](#updating)
- [Uninstalling](#uninstalling)
- [Troubleshooting](#troubleshooting)
- [Working on this repo](#working-on-this-repo)

## What you get

| Area | What's installed |
| --- | --- |
| Languages | Node LTS, Python and Ruby (latest) via [mise](https://mise.jdx.dev); Rust stable via [rustup](https://rustup.rs) with clippy, rustfmt and rust-analyzer |
| JS / Python | pnpm, bun, uv, ruff |
| Agents | [Claude Code](https://claude.com/claude-code), plus personal instructions in `~/.claude/CLAUDE.md` describing this toolchain |
| Agent-friendly CLIs | `gh`, `rg`, `fd`, `ast-grep`, `jq`, `yq`, `just`, `watchexec`, `shellcheck`, `shfmt` |
| Shell | zsh with starship prompt, fzf, zoxide, direnv, autosuggestions, syntax highlighting |
| Git | lazygit, delta, and modern defaults: `main`, zdiff3 conflicts, rerere, histogram diffs, auto-setup remotes |
| Editor / terminal | vim (fzf, fugitive, gitgutter, polyglot, gruvbox), tmux (session restore, vi copy mode) |
| macOS only | Homebrew, headers for native gems (openssl, libyaml, libpq), Ghostty, JetBrains Mono Nerd Font |

Agent-focused details:

- **Tools resolve in every shell.** PATH is set for interactive and non-interactive shells alike,
  so Claude Code, scripts and CI-style commands get the same `node`, `python`, `ruby` and `cargo`
  that you do.
- **Standard commands behave normally.** `ls`, `cat`, `grep` and `find` are never aliased, so
  agent-run and pasted commands produce the output they expect.
- **Projects pin their own versions.** mise reads `mise.toml`, `.nvmrc`, `.node-version`,
  `.ruby-version` and `.python-version`, and switches versions when you `cd`.
- **Agents' local files stay untracked.** The global gitignore covers `.claude/settings.local.json`,
  `CLAUDE.local.md` and `mise.local.toml`.

## Install

### Requirements

- macOS (Apple silicon or Intel) on a version Homebrew supports, or Linux with apt
  (Debian/Ubuntu), dnf (Fedora) or pacman (Arch)
- `curl`, and `sudo` for system packages
- A few GB of disk space; the first run takes several minutes

### New machine

```sh
curl -fsSL https://raw.githubusercontent.com/stephencarr/.dotfiles/master/bootstrap.sh | bash
```

On macOS without the Xcode Command Line Tools, this opens Apple's installer first. Accept it,
then run the command again.

Want a different location or branch? Set `DOTFILES`, `DOTFILES_REPO` or `DOTFILES_BRANCH`
before the command. Arguments go to `install.sh`:

```sh
curl -fsSL .../bootstrap.sh | bash -s -- --skip system
```

### Existing clone

```sh
~/.dotfiles/install.sh
```

### Prompts

The installer may ask for:
- your sudo password (system packages)
- your git name and email, if they aren't set yet (or set `GIT_NAME` and `GIT_EMAIL` first)
- your login password, to make zsh your default shell

It runs without prompts when there's no terminal; it then prints what it skipped.

### After installing

```sh
exec zsh -l       # load the new shell
claude            # sign in to Claude Code
gh auth login     # sign in to GitHub, then: gh auth setup-git
```

## What the installer changes

| Step | Changes |
| --- | --- |
| `system` | macOS: installs Homebrew, then everything in `Brewfile`. Linux: installs git, curl, zsh, tmux, vim and build headers with the system package manager. |
| `link` | Symlinks configs into `$HOME` (table below). Anything already there is moved to `~/.dotfiles_backup/<timestamp>/`. |
| `shell` | Clones zsh plugins into `~/.local/share/zsh/plugins`, adds one line to `~/.bashrc` and `~/.profile` so bash gets the same PATH, makes zsh your login shell. |
| `git` | Creates `~/.gitconfig` (if missing) with your name and email. |
| `tools` | Installs mise to `~/.local/bin`, then the tools in `mise/config.toml` into `~/.local/share/mise`. |
| `rust` | Installs rustup and stable Rust into `~/.rustup` and `~/.cargo`. |
| `claude` | Installs Claude Code to `~/.local/bin` (it updates itself after that). |
| `editor` | Installs vim plugins into `~/.vim/plugged` and tmux plugins into `~/.tmux/plugins`. |
| `ssh` | **Opt-in only.** Links `ssh/config` to `~/.ssh/config`. |

Links created by `link`:

| Repo file | Linked to | Purpose |
| --- | --- | --- |
| `zsh/zshenv`, `zsh/zprofile` | `~/.zshenv`, `~/.zprofile` | Load `shell/env.sh` (PATH, XDG dirs, EDITOR) in every zsh |
| `zsh/zshrc` (+ `aliases.zsh`) | `~/.zshrc` | Interactive shell |
| `git/config`, `git/ignore` | `~/.config/git/config`, `~/.config/git/ignore` | Shared git settings and global ignores |
| `mise/config.toml` | `~/.config/mise/config.toml` | Global tool versions |
| `claude/CLAUDE.md` | `~/.claude/CLAUDE.md` | Your instructions for Claude Code in every project |
| `tmux/tmux.conf` | `~/.tmux.conf` | tmux |
| `vim/vimrc` | `~/.vimrc` | vim |
| `starship/starship.toml` | `~/.config/starship.toml` | Prompt |

Because these are symlinks, editing `~/.zshrc` edits the repo. Commit the change, or move
machine-specific bits to a local file (see [Customizing](#customizing)).

## Daily use

**Shell aliases:** `c` (claude), `g` (git), `lg` (lazygit), `pn` (pnpm), `be` (bundle exec),
`ll` / `la` / `lt` (eza listings), `mkcd <dir>`. Also `z <partial-name>` to jump to directories
(zoxide), `Ctrl-r` for fuzzy history and `Ctrl-t` for fuzzy file search (fzf).

**Git aliases:** `st`, `co`, `sw`, `br`, `df`, `aa`, `ap`, `cia` (amend without editing),
`lf` (one-line log), `graph`, `put` (push and set upstream), `putf` (same, with
`--force-with-lease`), `cleanup` (delete merged branches except main, master and develop).

**tmux** (prefix `Ctrl-s`): `v` vertical split, `s` horizontal split, `c` new window (all open
in the current directory), `S` choose session, `r` reload config, `I` install plugins. Sessions
are saved and restored automatically.

**vim:** `Ctrl-p` files, `Ctrl-b` buffers, `Ctrl-f` ripgrep search, `<leader>c` commands,
`:Git` for fugitive.

**Starting projects:**

```sh
mise use node@22          # pin a version for this project (writes mise.toml)
pnpm create vite@latest   # React + TypeScript
uv init                   # Python
bundle init               # Ruby (or: gem install rails && rails new app)
cargo new app             # Rust
```

## Customizing

Machine-specific settings go in files the repo doesn't track:

| File | For |
| --- | --- |
| `~/.zshrc.local` | Interactive aliases, functions, work-specific shortcuts |
| `~/.config/shell/local.sh` | Env vars and PATH additions that every shell (and agent) should see. POSIX sh. |
| `~/.gitconfig` | Git identity, credential helpers, work overrides (read after the shared config) |

Changes for every machine go in the repo:

- **Add a global tool:** `mise use -g <tool>@latest`. This writes to `mise/config.toml`;
  commit it.
- **Change your Claude Code instructions:** edit `claude/CLAUDE.md`.
- **Add a macOS app or font:** add it to `Brewfile`.
- **Add a config file:** see [AGENTS.md](AGENTS.md#common-changes).

## Updating

```sh
cd ~/.dotfiles && git pull && ./install.sh   # configs + any new tools
mise upgrade                                  # newer versions of "latest" tools
rustup update
brew upgrade                                  # macOS
```

Claude Code updates itself.

## Uninstalling

```sh
~/.dotfiles/uninstall.sh
```

This removes the symlinks and the bash/profile hook. Installed tools, `~/.gitconfig` and
`~/.dotfiles_backup/` stay; restore earlier files from the backup folder if you want them.

## Troubleshooting

**A step failed.** The summary names the failed steps; fix the cause and run just those, for
example `./install.sh tools`. Other steps have already completed.

**No sudo on this machine.** Run `./install.sh --skip system`. Everything else installs into
your home directory; you'll need git, curl, zsh and a C compiler from somewhere else.

**mise hits GitHub rate limits.** Run `gh auth login` first (the installer uses its token),
or set `GITHUB_TOKEN`, then re-run `./install.sh tools`.

**`node`, `python` or `ruby` points at the system version.** Open a new login shell
(`exec zsh -l`) and check `which -a node`; mise's shims should come before `/usr/bin`. Inside a
project, `mise ls` shows which version applies and why.

**Shift+Enter doesn't make a new line in Claude Code inside tmux.** Reload the config
(`prefix r`) or restart tmux; the config enables extended keys. Your terminal must send them
too; running `/terminal-setup` inside Claude Code configures supported terminals.

**Strange characters in the prompt or `ll`.** Set your terminal font to a Nerd Font (the
Brewfile installs JetBrains Mono Nerd Font).

## Working on this repo

[AGENTS.md](AGENTS.md) describes how the pieces fit together, the rules changes must follow,
and recipes for common edits. It is written for coding agents but works for people too.
Before committing, run the offline test, which uses a throwaway home directory:

```sh
./test.sh
```

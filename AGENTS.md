# Working on this repo (for coding agents)

These are Stephen's dotfiles. `bootstrap.sh` clones the repo and runs `install.sh`, which
installs tools and symlinks the configs here into `$HOME` on macOS and Linux. Read this file
before changing anything; the README covers usage for humans.

## Two different CLAUDE.md files

- `CLAUDE.md` at the repo root: instructions for working **on this repo** (it imports this file).
- `claude/CLAUDE.md`: the user's **global** instructions for every project. It is symlinked to
  `~/.claude/CLAUDE.md`. Only edit it when the user asks to change their global preferences, and
  never put notes about maintaining this repo there.

## How it fits together

```
bootstrap.sh ──> install.sh ──sources──> lib.sh (LINKS map, logging, os/has helpers)
                     │
                     ├─ step_system   Homebrew + Brewfile (macOS) / apt, dnf, pacman (Linux)
                     ├─ step_link     symlink every LINKS entry, backing up existing files
                     ├─ step_shell    zsh plugins, ~/.bashrc + ~/.profile hook, chsh
                     ├─ step_git      ~/.gitconfig as a real file holding identity
                     ├─ step_tools    mise, then `mise install` from mise/config.toml
                     ├─ step_rust     rustup + components
                     ├─ step_claude   Claude Code native installer
                     └─ step_ssh      opt-in only
uninstall.sh ──sources──> lib.sh (removes LINKS and the shell hook line)
```

Shell startup:

| File | Runs for | Job |
| --- | --- | --- |
| `shell/env.sh` | every shell: zsh via `~/.zshenv` and `~/.zprofile`, bash via `~/.bashrc` and `~/.profile` | XDG vars, EDITOR, PATH order: `~/.local/bin` > mise shims > `~/.cargo/bin` > Homebrew > system |
| `zsh/zshrc` | interactive zsh only | history, completion, tool hooks, prompt, aliases, plugins |
| `zsh/aliases.zsh` | interactive zsh only | short names; never redefines standard commands |

`~/.zprofile` sources `env.sh` a second time because macOS `/etc/zprofile` runs `path_helper`,
which moves system directories (with Apple's old ruby and python) ahead of mise.

Git uses two layers: `git/config` is linked to `~/.config/git/config` (shared settings), and
`~/.gitconfig` is a regular per-machine file holding identity and anything written by
`git config --global`. Git reads `~/.gitconfig` second, so it overrides the shared file.

## Rules

1. **Keep `install.sh` idempotent.** A second run must change nothing. Each step runs as
   `(set -e; step_x)` in a subshell so one failure doesn't stop the rest; don't add `set -e` at
   the top level, and don't call `exit` inside a step (use `return 1`).
2. **Stay compatible with bash 3.2** (macOS `/bin/bash`) in `install.sh`, `uninstall.sh`,
   `bootstrap.sh`, `lib.sh` and `test.sh`. That rules out associative arrays, `mapfile`,
   `${var,,}`, `declare -n`, and `"${arr[@]}"` on a possibly empty array under `set -u` (use
   `${arr[@]+"${arr[@]}"}`).
3. **Prompts read from `/dev/tty`, guarded by `have_tty`.** Under `curl ... | bash`, standard
   input is the script itself. With no terminal, skip the prompt and `warn` with the command to
   run later; never block.
4. **`shell/env.sh` is POSIX sh, silent and fast.** It runs for every shell, including the
   non-interactive ones Claude Code and other agents spawn. No output, no subprocesses, no
   `eval "$(tool init)"`. Interactive hooks belong in `zsh/zshrc`.
5. **Don't alias or wrap standard commands** (`ls`, `cat`, `grep`, `find`, `cd`, `rm`). Agents
   and pasted commands depend on their normal output and flags. Add new names instead.
6. **Every tool hook in `zshrc` is guarded** with `(( $+commands[tool] ))` so a fresh or partial
   install still starts cleanly.
7. **No machine-specific data, secrets or identity in the repo.** These go in untracked local
   files: `~/.gitconfig`, `~/.zshrc.local`, `~/.config/shell/local.sh`.
8. **Install tools in the right place:**
   - Developer CLIs and language runtimes go in `mise/config.toml`, so macOS and Linux match.
     Check the name exists with `mise registry <name>`.
   - Rust toolchains and components go through rustup (`step_rust`).
   - System libraries, GUI apps and fonts for macOS go in `Brewfile`.
   - Linux system packages go in `step_system`, for apt, dnf **and** pacman.
9. **Never run `install.sh` against the real `$HOME` to test.** Use `./test.sh`, or
   `HOME=$(mktemp -d) ./install.sh <steps>`.
10. **Prefer built-ins over add-ons.** The user removed starship, eza, bat, Nerd Fonts, vim-plug
    and tmux's TPM as antiquated clutter. Don't reintroduce prompt frameworks, plugin managers,
    themes or cosmetic replacements for standard tools. Before adding any tool, make sure it does
    real work for development or for agents, and ask the user if in doubt.
11. **Keep docs in sync:** a new step, link or tool means updating the README tables and, if it
    changes how things fit together, this file.
12. **When removing or moving a linked file,** add its old `$HOME` path to the stale-link list in
    `step_link`, so re-running the installer cleans up the broken link.

## Common changes

**Add a config file:** put it in a folder named after the tool, add a `"repo/path:home/path"`
entry to `LINKS` in `lib.sh`, add a row to the README layout table, and run `./test.sh` (it
checks every `LINKS` entry).

**Add a global CLI tool:** add `name = "latest"` to `mise/config.toml`. If it needs shell
integration, add a guarded hook in `zsh/zshrc`. If agents should know about it, mention it in
`claude/CLAUDE.md` (with the user's agreement, since that file is global).

**Add an install step:** write `step_<name>`, add it to `ALL_STEPS` (or `OPTIONAL_STEPS` if it
should only run when asked) in the right order, and describe it in `usage()` and the README.

**Change PATH or env:** edit `shell/env.sh` and keep it POSIX (`shellcheck -s sh shell/env.sh`).
Use `_dotfiles_path_prepend`, which moves an entry to the front without duplicating it.

## Testing

```sh
./test.sh
```

This is offline and safe: it runs the `link` and `git` steps in a throwaway HOME, then checks
shellcheck, zsh syntax, every link, backups, migration from the old layout, idempotency, PATH
in `zsh -c`, `sh` and interactive zsh, the tmux and vim configs, and `uninstall.sh`. It exits
non-zero on the first failure. Run it before every commit.

Not covered, because it needs network access or another OS: the `system`, `shell` (plugin
clones), `tools`, `rust` and `claude` steps, and anything macOS-specific. When you
change one of those, run that step in a throwaway HOME where the network allows, for example:

```sh
HOME=$(mktemp -d) ./install.sh tools
```

Then say plainly in your summary what was and wasn't exercised.

## Known limits

- Linux support covers Debian/Ubuntu (apt), Fedora (dnf) and Arch (pacman). Other distros skip
  system packages with a warning.
- `bootstrap.sh` clones the `master` branch, the repo's default.
- `ssh/config` has only a generic `Host *` block, which uses the macOS-only `UseKeychain`
  option. It is opt-in (`./install.sh ssh`). Never add real hostnames or IPs to it: the repo is
  public.

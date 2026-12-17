#!/usr/bin/env bash
# shellcheck disable=SC2088  # "~/" in log messages is display text
# Idempotent setup. Safe to re-run; run individual steps with ./install.sh <step>...
set -uo pipefail

# shellcheck source=lib.sh
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

ALL_STEPS=(system link shell git tools rust claude editor)
OPTIONAL_STEPS=(ssh)

usage() {
  cat <<EOF
Usage: ./install.sh [--skip <step>]... [step...]

Steps (default: all of them, in this order):
  system   OS packages: Homebrew + Brewfile on macOS, apt/dnf/pacman on Linux (needs sudo)
  link     Symlink configs into \$HOME (existing files go to ~/.dotfiles_backup/)
  shell    zsh plugins, bash/profile env hook, make zsh the login shell
  git      Ensure ~/.gitconfig exists for identity and machine-local settings
  tools    mise + everything in mise/config.toml (node, python, ruby, CLIs)
  rust     rustup with stable, clippy, rustfmt, rust-analyzer
  claude   Claude Code CLI
  editor   vim-plug plugins and tmux plugins

Opt-in steps (never run by default):
  ssh      Symlink ssh/config to ~/.ssh/config
EOF
}

# --- system ---------------------------------------------------------------

sudo_cmd() {
  if [ "$(id -u)" -eq 0 ]; then
    "$@"
  elif has sudo; then
    sudo "$@"
  else
    err "need root for: $*  (install sudo or run './install.sh --skip system')"
    return 1
  fi
}

step_system() {
  case "$(os)" in
    macos)
      if ! has brew; then
        for b in /opt/homebrew/bin/brew /usr/local/bin/brew; do
          [ -x "$b" ] && eval "$("$b" shellenv)" && break
        done
      fi
      if ! has brew; then
        info "Installing Homebrew (also installs Xcode Command Line Tools)"
        local installer
        installer="$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
        if [ -r /dev/tty ]; then
          /bin/bash -c "$installer" </dev/tty
        else
          NONINTERACTIVE=1 /bin/bash -c "$installer"
        fi
        for b in /opt/homebrew/bin/brew /usr/local/bin/brew; do
          [ -x "$b" ] && eval "$("$b" shellenv)" && break
        done
      fi
      brew bundle --file="$DOTFILES/Brewfile"
      ;;
    linux)
      if has apt-get; then
        sudo_cmd apt-get update -qq
        sudo_cmd env DEBIAN_FRONTEND=noninteractive apt-get install -y -qq \
          git curl ca-certificates unzip zsh tmux vim \
          build-essential pkg-config libssl-dev libyaml-dev zlib1g-dev \
          libffi-dev libreadline-dev libpq-dev
      elif has dnf; then
        sudo_cmd dnf install -y -q \
          git curl unzip zsh tmux vim-enhanced gcc gcc-c++ make pkgconf-pkg-config \
          openssl-devel libyaml-devel zlib-devel libffi-devel readline-devel libpq-devel
      elif has pacman; then
        sudo_cmd pacman -Sy --needed --noconfirm \
          git curl unzip zsh tmux vim base-devel openssl libyaml zlib libffi readline postgresql-libs
      else
        warn "No supported package manager (apt, dnf, pacman). Install git, curl, zsh, tmux, vim and a C toolchain yourself."
      fi
      ;;
    *)
      warn "Unsupported OS: $(uname -s)"
      ;;
  esac
}

# --- link -----------------------------------------------------------------

step_link() {
  local backup_dir
  backup_dir="$HOME/.dotfiles_backup/$(date +%Y%m%d-%H%M%S)"

  # Links left over from the old flat layout of this repo.
  local old
  for old in .vim .gitconfig .gitignore; do
    if [ -L "$HOME/$old" ] && [[ "$(readlink "$HOME/$old")" == "$DOTFILES"/* ]]; then
      rm "$HOME/$old"
      ok "removed old link ~/$old"
    fi
  done

  local entry src dst
  for entry in "${LINKS[@]}"; do
    src="$DOTFILES/${entry%%:*}"
    dst="$HOME/${entry#*:}"

    if [ -L "$dst" ] && [ "$(readlink "$dst")" = "$src" ]; then
      continue
    fi
    mkdir -p "$(dirname "$dst")"
    if [ -e "$dst" ] || [ -L "$dst" ]; then
      mkdir -p "$(dirname "$backup_dir/${entry#*:}")"
      mv "$dst" "$backup_dir/${entry#*:}"
      warn "backed up ~/${entry#*:} to $backup_dir/"
    fi
    ln -s "$src" "$dst"
    ok "~/${entry#*:} -> ${entry%%:*}"
  done
}

# --- shell ----------------------------------------------------------------

step_shell() {
  local plugin_dir="${XDG_DATA_HOME:-$HOME/.local/share}/zsh/plugins" p
  mkdir -p "$plugin_dir"
  for p in zsh-autosuggestions zsh-syntax-highlighting; do
    if [ -d "$plugin_dir/$p/.git" ]; then
      git -C "$plugin_dir/$p" pull -q --ff-only || warn "could not update $p"
    else
      git clone -q --depth 1 "https://github.com/zsh-users/$p" "$plugin_dir/$p"
      ok "installed $p"
    fi
  done

  # bash and sh login shells (scripts, CI, some agents) get the same PATH as zsh.
  local rc line=". \"$DOTFILES/shell/env.sh\" $HOOK_MARKER"
  for rc in "$HOME/.bashrc" "$HOME/.profile"; do
    if ! grep -qF "$HOOK_MARKER" "$rc" 2>/dev/null; then
      printf '\n%s\n' "$line" >>"$rc"
      ok "added env hook to ${rc/#$HOME/~}"
    fi
  done

  local zsh_path current
  zsh_path="$(command -v zsh || true)"
  current="${SHELL:-}"
  if [ -z "$zsh_path" ]; then
    warn "zsh not installed; skipping login shell change"
  elif [ "$(basename "$current")" != zsh ]; then
    if ! grep -qx "$zsh_path" /etc/shells 2>/dev/null; then
      warn "$zsh_path is not in /etc/shells; add it, then run: chsh -s $zsh_path"
    elif [ "$(id -u)" -eq 0 ]; then
      chsh -s "$zsh_path" "$(id -un)" && ok "login shell is now zsh"
    elif [ -r /dev/tty ]; then
      chsh -s "$zsh_path" </dev/tty && ok "login shell is now zsh"
    else
      warn "run 'chsh -s $zsh_path' to make zsh your login shell"
    fi
  fi
}

# --- git ------------------------------------------------------------------

step_git() {
  # Shared settings live in ~/.config/git/config (this repo). ~/.gitconfig holds identity
  # and anything tools write with `git config --global`, so it must exist and not be a link.
  touch "$HOME/.gitconfig"

  local key var prompt value
  for key in user.name user.email; do
    if [ -n "$(git config --global "$key" || true)" ]; then
      continue
    fi
    case "$key" in
      user.name) var="${GIT_NAME:-}" prompt="Git name: " ;;
      user.email) var="${GIT_EMAIL:-}" prompt="Git email: " ;;
    esac
    value="$var"
    if [ -z "$value" ] && [ -r /dev/tty ]; then
      read -r -p "$prompt" value </dev/tty || true
    fi
    if [ -n "$value" ]; then
      git config --global "$key" "$value"
      ok "set $key"
    else
      warn "$key not set; run: git config --global $key \"...\""
    fi
  done
}

# --- tools ----------------------------------------------------------------

step_tools() {
  export PATH="$HOME/.local/bin:$PATH"
  if ! has mise; then
    info "Installing mise"
    curl -fsSL https://mise.run | sh
  fi

  # Authenticated GitHub requests avoid rate limits while mise downloads ~25 tools.
  if [ -z "${GITHUB_TOKEN:-}" ] && has gh && gh auth token >/dev/null 2>&1; then
    GITHUB_TOKEN="$(gh auth token)"
    export GITHUB_TOKEN
  fi

  mise trust --quiet "$HOME/.config/mise/config.toml" >/dev/null 2>&1 || true
  info "Installing tools from mise/config.toml (first run takes a few minutes)"
  mise install --yes
  mise reshim
}

# --- rust -----------------------------------------------------------------

step_rust() {
  local rustup="$HOME/.cargo/bin/rustup"
  if ! [ -x "$rustup" ] && ! has rustup; then
    info "Installing rustup"
    curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs |
      sh -s -- -y --no-modify-path --profile minimal --default-toolchain stable
  fi
  has rustup && rustup="$(command -v rustup)"
  "$rustup" component add clippy rustfmt rust-analyzer
}

# --- claude ---------------------------------------------------------------

step_claude() {
  export PATH="$HOME/.local/bin:$PATH"
  if has claude; then
    ok "Claude Code already installed ($(claude --version 2>/dev/null | head -1)); it updates itself"
    return 0
  fi
  info "Installing Claude Code"
  curl -fsSL https://claude.ai/install.sh | bash
}

# --- editor ---------------------------------------------------------------

step_editor() {
  if has vim; then
    vim -E -s -u "$HOME/.vimrc" +PlugInstall +qall </dev/null || warn "vim plugin install reported errors"
    ok "vim plugins"
  fi

  local tpm="$HOME/.tmux/plugins/tpm"
  if [ ! -d "$tpm" ]; then
    git clone -q --depth 1 https://github.com/tmux-plugins/tpm "$tpm"
  fi
  if has tmux; then
    "$tpm/bin/install_plugins" >/dev/null || warn "tmux plugin install reported errors"
    ok "tmux plugins"
  fi
}

# --- ssh (opt-in) ---------------------------------------------------------

step_ssh() {
  mkdir -p "$HOME/.ssh"
  chmod 700 "$HOME/.ssh"
  chmod 600 "$DOTFILES/ssh/config"
  local dst="$HOME/.ssh/config"
  if [ -L "$dst" ] && [ "$(readlink "$dst")" = "$DOTFILES/ssh/config" ]; then
    return 0
  fi
  if [ -e "$dst" ] || [ -L "$dst" ]; then
    mv "$dst" "$dst.backup.$(date +%Y%m%d-%H%M%S)"
    warn "backed up existing ~/.ssh/config"
  fi
  ln -s "$DOTFILES/ssh/config" "$dst"
  ok "~/.ssh/config -> ssh/config"
}

# --- main -----------------------------------------------------------------

main() {
  local steps=() skip=() arg
  while [ $# -gt 0 ]; do
    arg="$1"
    case "$arg" in
      -h | --help) usage; return 0 ;;
      --skip) shift; skip+=("${1:?--skip needs a step name}") ;;
      -*) err "unknown option: $arg"; usage; return 2 ;;
      *) steps+=("$arg") ;;
    esac
    shift
  done
  [ ${#steps[@]} -eq 0 ] && steps=("${ALL_STEPS[@]}")

  local s known
  for s in "${steps[@]}" ${skip[@]+"${skip[@]}"}; do
    known=0
    for k in "${ALL_STEPS[@]}" "${OPTIONAL_STEPS[@]}"; do [ "$s" = "$k" ] && known=1; done
    if [ $known -eq 0 ]; then err "unknown step: $s"; usage; return 2; fi
  done

  info "dotfiles: $DOTFILES ($(os))"
  local failed=() rc
  for s in "${steps[@]}"; do
    if [[ " ${skip[*]-} " == *" $s "* ]]; then
      info "skip $s"
      continue
    fi
    info "$s"
    (set -e; "step_$s")
    rc=$?
    [ $rc -ne 0 ] && failed+=("$s") && err "$s failed (exit $rc)"
  done

  echo
  if [ ${#failed[@]} -gt 0 ]; then
    err "Failed steps: ${failed[*]}. Fix the cause and re-run: ./install.sh ${failed[*]}"
    return 1
  fi
  ok "Done."
  cat <<EOF

Next:
  exec zsh -l           # or open a new terminal
  claude                # sign in to Claude Code
  gh auth login         # GitHub CLI, then: gh auth setup-git
Machine-only settings go in ~/.gitconfig, ~/.zshrc.local and ~/.config/shell/local.sh.
EOF
}

main "$@"

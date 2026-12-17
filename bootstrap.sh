#!/usr/bin/env bash
# One-command setup for a new machine:
#   curl -fsSL https://raw.githubusercontent.com/stephencarr/.dotfiles/master/bootstrap.sh | bash
# Arguments after `bash -s --` are passed to install.sh.
set -euo pipefail

REPO="${DOTFILES_REPO:-https://github.com/stephencarr/.dotfiles.git}"
DIR="${DOTFILES:-$HOME/.dotfiles}"
BRANCH="${DOTFILES_BRANCH:-}"

say() { printf '==> %s\n' "$*"; }

need_git() {
  case "$(uname -s)" in
    Darwin)
      # Without Command Line Tools, /usr/bin/git is a stub that opens a GUI prompt.
      xcode-select -p >/dev/null 2>&1 && return 0
      say "Installing Xcode Command Line Tools (accept the dialog, then re-run this command)"
      xcode-select --install || true
      exit 1
      ;;
    Linux)
      command -v git >/dev/null 2>&1 && return 0
      local sudo=""
      [ "$(id -u)" -ne 0 ] && sudo="sudo"
      if command -v apt-get >/dev/null 2>&1; then
        $sudo apt-get update -qq && $sudo apt-get install -y -qq git curl ca-certificates
      elif command -v dnf >/dev/null 2>&1; then
        $sudo dnf install -y -q git curl
      elif command -v pacman >/dev/null 2>&1; then
        $sudo pacman -Sy --needed --noconfirm git curl
      else
        echo "Install git, then re-run." >&2
        exit 1
      fi
      ;;
  esac
}

need_git

if [ -d "$DIR/.git" ]; then
  say "Updating $DIR"
  git -C "$DIR" pull --ff-only
else
  say "Cloning $REPO into $DIR"
  git clone ${BRANCH:+--branch "$BRANCH"} "$REPO" "$DIR"
fi

exec "$DIR/install.sh" "$@"

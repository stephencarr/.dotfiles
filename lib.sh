# shellcheck shell=bash disable=SC2034
# Shared by install.sh and uninstall.sh. Not meant to be run directly.

DOTFILES="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"

# repo path : path relative to $HOME
LINKS=(
  "zsh/zshenv:.zshenv"
  "zsh/zprofile:.zprofile"
  "zsh/zshrc:.zshrc"
  "git/config:.config/git/config"
  "git/ignore:.config/git/ignore"
  "tmux/tmux.conf:.tmux.conf"
  "vim/vimrc:.vimrc"
  "starship/starship.toml:.config/starship.toml"
  "mise/config.toml:.config/mise/config.toml"
  "claude/CLAUDE.md:.claude/CLAUDE.md"
)

# Marks the line install.sh adds to ~/.bashrc and ~/.profile so uninstall can remove it.
HOOK_MARKER="# dotfiles: shell env"

if [ -t 1 ]; then
  _c_blue=$'\033[34m' _c_green=$'\033[32m' _c_yellow=$'\033[33m' _c_red=$'\033[31m' _c_off=$'\033[0m'
else
  _c_blue='' _c_green='' _c_yellow='' _c_red='' _c_off=''
fi
info() { printf '%s==>%s %s\n' "$_c_blue" "$_c_off" "$*"; }
ok()   { printf '%s ok%s %s\n' "$_c_green" "$_c_off" "$*"; }
warn() { printf '%s !!%s %s\n' "$_c_yellow" "$_c_off" "$*" >&2; }
err()  { printf '%sERR%s %s\n' "$_c_red" "$_c_off" "$*" >&2; }

has() { command -v "$1" >/dev/null 2>&1; }

# True only when a terminal can really be opened; /dev/tty exists even without one.
have_tty() { (: </dev/tty) 2>/dev/null; }

os() {
  case "$(uname -s)" in
    Darwin) echo macos ;;
    Linux) echo linux ;;
    *) echo unknown ;;
  esac
}

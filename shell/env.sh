# POSIX sh. Sourced by every shell (zsh via ~/.zshenv, bash via ~/.bashrc and ~/.profile),
# including the non-interactive shells that agents and scripts spawn, so keep it fast and quiet.

export XDG_CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
export XDG_DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"
export XDG_CACHE_HOME="${XDG_CACHE_HOME:-$HOME/.cache}"
export XDG_STATE_HOME="${XDG_STATE_HOME:-$HOME/.local/state}"

export EDITOR="${EDITOR:-vim}"
export VISUAL="${VISUAL:-$EDITOR}"

# Moves (or adds) a directory to the front of PATH. Re-sourcing after macOS path_helper,
# which pushes user entries behind /usr/bin, restores the intended order.
_dotfiles_path_prepend() {
  [ -d "$1" ] || return 0
  _dp_new=$1
  _dp_ifs=$IFS
  IFS=:
  for _dp in $PATH; do
    [ -n "$_dp" ] && [ "$_dp" != "$1" ] && _dp_new="$_dp_new:$_dp"
  done
  IFS=$_dp_ifs
  PATH=$_dp_new
  unset _dp _dp_new _dp_ifs
}

if [ -x /opt/homebrew/bin/brew ]; then
  export HOMEBREW_PREFIX=/opt/homebrew
elif [ -x /usr/local/bin/brew ]; then
  export HOMEBREW_PREFIX=/usr/local
fi
if [ -n "${HOMEBREW_PREFIX:-}" ]; then
  _dotfiles_path_prepend "$HOMEBREW_PREFIX/sbin"
  _dotfiles_path_prepend "$HOMEBREW_PREFIX/bin"
fi

# Last prepended wins: ~/.local/bin, then mise shims (node, python, ruby, CLIs), then cargo.
_dotfiles_path_prepend "$HOME/.cargo/bin"
_dotfiles_path_prepend "$XDG_DATA_HOME/mise/shims"
_dotfiles_path_prepend "$HOME/.local/bin"
export PATH
unset -f _dotfiles_path_prepend

# Machine-specific environment (tokens, work paths). Not tracked.
# shellcheck disable=SC1091
[ -r "$XDG_CONFIG_HOME/shell/local.sh" ] && . "$XDG_CONFIG_HOME/shell/local.sh"
true

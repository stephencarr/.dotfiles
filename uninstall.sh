#!/usr/bin/env bash
# Removes the symlinks and shell hooks install.sh created. Installed tools, ~/.gitconfig and
# backups in ~/.dotfiles_backup/ are left alone.
set -euo pipefail

# shellcheck source=lib.sh
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

entry=""
for entry in "${LINKS[@]}" "ssh/config:.ssh/config"; do
  src="$DOTFILES/${entry%%:*}"
  dst="$HOME/${entry#*:}"
  if [ -L "$dst" ] && [ "$(readlink "$dst")" = "$src" ]; then
    rm "$dst"
    ok "removed ~/${entry#*:}"
  fi
done

for rc in "$HOME/.bashrc" "$HOME/.profile"; do
  if [ -f "$rc" ] && grep -qF "$HOOK_MARKER" "$rc"; then
    grep -vF "$HOOK_MARKER" "$rc" >"$rc.tmp" && mv "$rc.tmp" "$rc"
    ok "removed env hook from ${rc/#$HOME/~}"
  fi
done

info "Restore earlier files from ~/.dotfiles_backup/ if you want them back."

#!/usr/bin/env bash
# shellcheck disable=SC2088  # "~/" in messages is display text
# Offline smoke test. Installs the link and git steps into a throwaway HOME and checks the
# result. Needs no network, no sudo, and never touches the real HOME.
set -euo pipefail
cd "$(dirname "$0")"
REPO="$(pwd -P)"

pass() { printf 'pass  %s\n' "$*"; }
fail() { printf 'FAIL  %s\n' "$*" >&2; exit 1; }
has() { command -v "$1" >/dev/null 2>&1; }

T="$(mktemp -d)"
trap 'tmux -L dotfiles-test kill-server 2>/dev/null || true; rm -rf "$T"' EXIT
H="$T/home"
mkdir -p "$H"

# --- static checks ---------------------------------------------------------
for f in install.sh uninstall.sh bootstrap.sh lib.sh test.sh; do bash -n "$f"; done
if has shellcheck; then
  shellcheck -x install.sh uninstall.sh bootstrap.sh lib.sh test.sh
  shellcheck -s sh shell/env.sh
  pass "shellcheck"
else
  printf 'skip  shellcheck (not installed)\n'
fi
if has zsh; then
  zsh -n zsh/zshenv zsh/zprofile zsh/zshrc zsh/aliases.zsh
  pass "zsh syntax"
fi
git config -f git/config --list >/dev/null && pass "git/config parses"

# --- install into the fake HOME ---------------------------------------------
# Simulate a machine with the old repo layout and an existing config file.
ln -s "$REPO/.vim" "$H/.vim"
mkdir -p "$H/.config"
ln -s "$REPO/starship/starship.toml" "$H/.config/starship.toml"
echo "pre-existing" >"$H/.zshrc"

run_install() {
  env -i HOME="$H" PATH="$PATH" SHELL=/bin/zsh GIT_NAME="Test User" GIT_EMAIL=test@example.com \
    ./install.sh "$@" </dev/null
}
run_install link git >"$T/first.log" 2>&1 || { cat "$T/first.log"; fail "install.sh link git"; }

# shellcheck source=lib.sh
. ./lib.sh
for entry in "${LINKS[@]}"; do
  dst="$H/${entry#*:}"
  [ "$(readlink "$dst")" = "$REPO/${entry%%:*}" ] || fail "~/${entry#*:} is not linked to ${entry%%:*}"
done
pass "all ${#LINKS[@]} links point into the repo"

for old in .vim .config/starship.toml; do
  [ ! -L "$H/$old" ] || fail "stale link ~/$old was not removed"
done
pass "stale links into the repo removed"

grep -rqx "pre-existing" "$H/.dotfiles_backup" || fail "existing ~/.zshrc was not backed up"
pass "existing files backed up"

[ "$(git config -f "$H/.gitconfig" user.email)" = test@example.com ] || fail "identity not in ~/.gitconfig"
git diff --quiet -- git/config || fail "install wrote into the repo's git/config"
pass "git identity stored in ~/.gitconfig, repo untouched"

run_install link git >"$T/second.log" 2>&1 || fail "second install run failed"
! grep -qE '^ (ok ~/|ok removed|ok set|!! )' "$T/second.log" || { cat "$T/second.log"; fail "second run was not a no-op"; }
pass "re-running is a no-op"

# --- PATH in non-interactive shells -------------------------------------------
shims="$H/.local/share/mise/shims"
mkdir -p "$shims"
printf '#!/bin/sh\necho shim\n' >"$shims/dotfiles-probe"
chmod +x "$shims/dotfiles-probe"
if has zsh; then
  out="$(env -i HOME="$H" PATH=/usr/bin:/bin zsh -c 'dotfiles-probe')"
  [ "$out" = shim ] || fail "zsh -c does not see mise shims"
  dupes="$(env -i HOME="$H" PATH=/usr/bin:/bin zsh -c '. ~/.zprofile; . ~/.zprofile; print -l ${(s.:.)PATH} | sort | uniq -d')"
  [ -z "$dupes" ] || fail "re-sourcing env duplicates PATH entries: $dupes"
  pass "zsh: non-interactive PATH, no duplicates"
  env -i HOME="$H" PATH=/usr/bin:/bin TERM=xterm-256color zsh -i -c 'exit' >"$T/zsh.log" 2>&1 ||
    { cat "$T/zsh.log"; fail "interactive zsh exited non-zero"; }
  [ ! -s "$T/zsh.log" ] || { cat "$T/zsh.log"; fail "interactive zsh printed output or errors"; }
  pass "zsh: interactive startup is clean"
fi
out="$(env -i HOME="$H" PATH=/usr/bin:/bin sh -c ". '$REPO/shell/env.sh'; dotfiles-probe")"
[ "$out" = shim ] || fail "sh does not see mise shims"
pass "sh: env.sh puts mise shims on PATH"

# --- tmux and vim configs -----------------------------------------------------
if has tmux; then
  env -i HOME="$H" PATH="$PATH" tmux -L dotfiles-test -f "$H/.tmux.conf" new-session -d 'sleep 5'
  [ "$(env -i HOME="$H" tmux -L dotfiles-test show -gv prefix)" = C-s ] || fail "tmux prefix not C-s"
  grep -q 'new-window -c "#{pane_current_path}"' <<<"$(env -i HOME="$H" tmux -L dotfiles-test list-keys)" ||
    fail "tmux 'c' binding lost pane_current_path"
  pass "tmux config loads"
fi
if has vim; then
  env -i HOME="$H" PATH="$PATH" timeout 60 vim -E -s -u "$H/.vimrc" \
    +"redir! > $T/vim.log" +messages +"redir END" +qall </dev/null || true
  ! grep -q 'Error detected' "$T/vim.log" || { cat "$T/vim.log"; fail "vimrc has errors"; }
  pass "vimrc loads"
fi

# --- uninstall ------------------------------------------------------------------
env -i HOME="$H" PATH="$PATH" ./uninstall.sh >/dev/null
for entry in "${LINKS[@]}"; do
  [ ! -L "$H/${entry#*:}" ] || fail "uninstall left ~/${entry#*:}"
done
pass "uninstall removes every link"

echo "All checks passed."

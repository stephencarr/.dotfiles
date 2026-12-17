# Short names for interactive use. Standard commands (ls, cat, grep, find) keep their
# usual behavior so pasted commands, scripts, and agents get the output they expect.

if (( $+commands[eza] )); then
  alias ll='eza -l --group-directories-first --git'
  alias la='eza -la --group-directories-first --git'
  alias lt='eza --tree --level=2 --group-directories-first'
else
  alias ll='ls -lh'
  alias la='ls -lAh'
fi

alias g='git'
alias lg='lazygit'
alias c='claude'
alias pn='pnpm'
alias be='bundle exec'

# Make a directory and cd into it.
mkcd() { mkdir -p -- "$1" && cd -- "$1"; }

# Personal instructions (all projects)

Project CLAUDE.md files and existing project conventions take precedence over this file.

## Toolchain on this machine

- Language versions come from mise. To pin one for a project, use `mise use node@22` (writes
  `mise.toml`). Don't install nvm, pyenv, rbenv, rvm or asdf.
- JavaScript/TypeScript: use the package manager the lockfile implies (`pnpm-lock.yaml` → pnpm,
  `package-lock.json` → npm, `yarn.lock` → yarn, `bun.lock` → bun). For new projects, use pnpm.
- Python: uv (`uv run`, `uv add`, `uv sync`); lint and format with ruff. No global `pip install`.
- Ruby: bundler; run project commands with `bundle exec`.
- Rust: cargo; check with `cargo clippy` and `cargo fmt`.
- Search with `rg` and `fd`; `ast-grep` is available for structural search and rewrites.
- GitHub: use `gh`.

## Working style

- Before calling work done, run the project's tests, type checks and linters that cover the change.
- Keep changes scoped to the request; mention unrelated problems instead of fixing them.
- Don't commit, push or open PRs unless asked.

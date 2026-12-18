# AGENTS.md

## Repo layout

This file (repo-root `AGENTS.md`) is project instructions for *this* repo only, read by every assistant; do not add a repo-root `CLAUDE.md`, since Claude Code skips `AGENTS.md` when one exists. The global Claude Code config lives in `includes/claude/` (`global-instructions.md`, linked as `~/.claude/CLAUDE.md` so AI config checks do not flag it as a project file; `settings.json`, `hooks/`) and is symlinked into `~/.claude/` by `scripts/setup_symlinks.sh`. Do not confuse the two.

## Package management

Two managers, split by how versions are handled:

- **Homebrew**, declared in `includes/homebrew/Brewfile`. Use for tools where tracking the latest rolling release is fine: CLI utilities, GUI apps (casks), Mac App Store apps, and build/library dependencies. Do not pin versions here.
- **Mise-en-place**, declared in `includes/mise/mise.toml`. Use for language runtimes and tooling that may need a specific version per project (node, python, go, opentofu, ansible, ...), even when the current pin is loose. Set an exact version when a project requires it; `latest` is fine otherwise (e.g. `uv`).

## Shell scripts

Variable naming: lowercase with underscores for locals (`config_file`, `reply`). UPPER_SNAKE_CASE only for exported environment variables and file-level constants set once (`C_RESET`, `HOMEBREW_NO_AUTO_UPDATE`). Prefer `local` inside functions.

Put a new setting in `.zprofile` if a script would need it too, since that file runs once at login and everything it exports is inherited: environment variables, `PATH`, `brew shellenv`. Put it in `.zshrc` if it only makes sense while typing at the prompt, since that file runs for every interactive shell: theme, completions, aliases, keybindings, and hooks like `mise activate` and `zoxide init`. Oh My Zsh parameters (`ZSH_THEME`, `HIST_STAMPS`) are the exception and stay in `.zshrc`, because `oh-my-zsh.sh` reads them when it is sourced there.

A script that depends on a tool the Brewfile step would have installed must guard on it and degrade to a `print_warn` plus `exit 0`, since that step is disabled here.

## Autonomous execution

Keep going when a step doesn't need my input. Put status notes in the same message as the next action.

Stop only when blocked, or before an action that is destructive or hard to undo: deleting data, force-pushing or rewriting published history, changes outside the repo, anything that touches prod/production, and anything visible to others (commits, pushes, PRs and MRs, messages, comments). Git operations still require my confirmation, enforced by the global permission rules and hooks.

Don't ask "should I continue?" and don't list options that don't block you.

## End-of-task report

Close a multi-step task with these sections, in this order, omitting empty ones. This is the one place a recap is wanted:

1. **Blocked on me**: decisions or actions you need from me
2. **Changed**: what now works, files modified
3. **Found**: problems or things noticed outside the scope

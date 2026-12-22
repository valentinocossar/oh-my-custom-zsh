# Oh My Custom Zsh

Personal dotfiles, a custom Oh My Zsh folder, and other utilities.

**DISCLAIMER:** this repo is specific for my personal workflow and configuration. Don't use it as is, fork and customize if you like it.

## Getting Started

### Prerequisites

- Ensure your GitHub account has the same SSH key configured and accessible at `~/.ssh/id_ed25519`.

### Clone repo and run script

To set up the environment automatically, clone this repository and run the setup script:

```bash
git clone git@github.com:valentinocossar/oh-my-custom-zsh.git ~/.oh-my-custom-zsh
cd ~/.oh-my-custom-zsh
./setup.sh
```

Follow the on-screen prompts! `setup.sh` is idempotent and safe to re-run.

## Project Structure

- `setup.sh`: main setup script
- `oh-my-custom-zsh.zsh`: `*.zsh` loader, sources the partials from `includes/zsh/`
- `scripts/`: individual installation and configuration scripts
- `includes/`: configuration files and folders to be symlinked
- `plugins/`: plugins for Oh My Zsh
- `themes/`: themes for Oh My Zsh

## Package management

Two managers, split by how versions are handled: **Homebrew** (`includes/homebrew/Brewfile`) for tools that can track the latest rolling release, **Mise-en-place** (`includes/mise/mise.toml`) for language runtimes and tooling that may need a specific version per project.

### Homebrew

Taps, formulae, casks and Mac App Store apps are declared in `includes/homebrew/Brewfile`. To manage them:

- **Install/sync what's declared**: `brew bundle install --global` (also run automatically by `setup.sh`).
- **Add or remove a package**: install/uninstall it normally with `brew`/`mas`, then regenerate the Brewfile from the current system state: `brew bundle dump --global --force --taps --brews --casks --mas`. Do not hand-edit the ordering of the file, always regenerate it with `--force` so the diff only shows the actual package change.
- **Remove packages no longer declared in the Brewfile**: `brew bundle cleanup --global --taps --brews --casks --mas` performs a dry run only, it lists what would be removed and requires a separate `--force` run to actually remove anything. `setup.sh` runs this dry run automatically at the end and, if it finds anything to remove, asks for interactive `[y/N]` confirmation before re-running it with `--force`.

### Mise-en-place

Runtimes and their versions are declared in `includes/mise/mise.toml` (symlinked and installed by `setup.sh`). Edit the file to add or bump a tool, then run `mise install`.

A daily LaunchAgent upgrades the tools within their pins every day at 21:00 and asks about new major versions. To be asked again about a version you ignored, delete its line from `~/.local/state/mise-upgrade/ignored`.

A new Python minor also reinstalls the global `pipx:` tools and prunes the old Python. If the reinstall fails, the chain stops and the old version stays: revert, then reinstall the tools.

```bash
git checkout includes/mise/mise.toml
mise ls --current --json | jq -r 'keys[] | select(startswith("pipx:"))' | xargs mise install -f
```

## Restore Claude Code sessions

Reopens the Claude Code sessions left open by a closed terminal or a reboot, as new tabs of the current iTerm2 window (or a new one if none is open). A Claude Code hook (`includes/claude/hooks/`) tracks every session in `~/.claude/active-sessions/` and forgets it on a deliberate exit: `/exit`, `/quit`, `/clear`, Ctrl+D or Ctrl+C pressed twice. Closing the window keeps it.

```bash
claude-restore            # add --dry-run to print the commands only
```

A terminal attached to a background session reattaches to it. Running sessions are skipped, while missing directories and sessions without messages are forgotten. To forget one by hand, delete its file from `~/.claude/active-sessions/`.

## Backups

### SSH keys

Encrypt the whole `~/.ssh` folder into a desired location (prompts for a password twice):

```bash
tar -czf - -C ~ --exclude .ssh/agent .ssh | openssl enc -aes-256-cbc -salt -pbkdf2 -iter 600000 -out ~/path/to/ssh-backup.tar.gz.enc
```

Decrypt and restore it into `~` (overwrites files with the same name in `~/.ssh`):

```bash
openssl enc -d -aes-256-cbc -pbkdf2 -iter 600000 -in ~/path/to/ssh-backup.tar.gz.enc | tar -xzf - -C ~
```

Decryption must use the same cipher and `-iter` value. A wrong password fails with `bad decrypt`.

### TablePro

Export the app settings:

```bash
defaults export com.TablePro ~/Library/Mobile\ Documents/com~apple~CloudDocs/Apps\ Config/TablePro/com.TablePro.plist
```

Import them while TablePro is closed:

```bash
defaults import com.TablePro ~/Library/Mobile\ Documents/com~apple~CloudDocs/Apps\ Config/TablePro/com.TablePro.plist
```

## Authors

- [Valentino](https://github.com/valentinocossar)

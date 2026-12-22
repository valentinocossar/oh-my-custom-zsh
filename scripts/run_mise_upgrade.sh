#!/bin/bash
#
# Upgrade every global mise tool within its pinned version, then ask about
# tools whose pin has a newer line (node 28, python 3.16, bun 2, ...).
# Run daily by the LaunchAgent that setup_mise_upgrade_agent.sh installs;
# safe to run by hand.

set -e

source "$(dirname "$0")/utils.sh"

REPO_DIR="$(cd "$(dirname "$0")/.." && pwd)"
IGNORED_FILE="${XDG_STATE_HOME:-$HOME/.local/state}/mise-upgrade/ignored"

if ! command -v mise >/dev/null 2>&1 || ! command -v jq >/dev/null 2>&1; then
  print_warn "mise or jq not found, skipping upgrade."
  exit 0
fi

# Only the global config, not the tools of whatever project launchd starts in
cd "$HOME"

# Prints the newer line of a tool, if one exists past its pinned version
newer_line() {
  local tool=$1 pinned=$2

  # Odd node majors never become LTS, so only an LTS release counts as a new line
  if [ "$tool" = node ]; then
    local lts
    lts=$(mise latest node@lts)
    lts=${lts%%.*}
    if [[ "$pinned" =~ ^[0-9]+$ ]] && [ "$lts" -gt "$pinned" ]; then
      echo "$lts"
    fi
    return 0
  fi

  mise outdated --bump --json "$tool@$pinned" | jq -r --arg tool "$tool" '.[$tool].bump // empty'
}

ask_about_new_lines() {
  local summary=$1 command=$2

  osascript - "$summary" "$command" <<'EOF'
on run argv
  set answer to display dialog "New versions available:" & return & return & (item 1 of argv) & return & "Command:" & return & (item 2 of argv) with title "mise" buttons {"Ignore", "Later", "Open in iTerm2"} default button "Open in iTerm2" giving up after 14400
  if gave up of answer then return "Later"
  return button returned of answer
end run
EOF
}

# Types the command without running it, so it can be reviewed first
open_in_iterm() {
  osascript - "$1" <<'EOF'
on run argv
  tell application id "com.googlecode.iterm2"
    activate
    set new_window to (create window with default profile)
    tell current session of new_window to write text (item 1 of argv) newline false
  end tell
end run
EOF
}

print_step "Upgrading mise tools within their pinned versions..."
if ! mise upgrade --yes; then
  print_error "mise upgrade failed."
  osascript -e 'display notification "mise upgrade failed, see ~/Library/Logs/mise-upgrade.log" with title "mise"'
fi

print_step "Checking for new versions past the pins..."
summary=""
new_lines=()
bumps=()
use_args=()
while read -r tool; do
  read -ra requested <<< "$(mise tool "$tool" --requested)"
  pinned=${requested[0]}
  [ "$pinned" = latest ] && continue

  line=$(newer_line "$tool" "$pinned")
  [ -z "$line" ] && continue
  grep -qxF "$tool@$line" "$IGNORED_FILE" 2>/dev/null && continue

  print_log "$tool: $pinned -> $line"
  summary+="$tool $pinned → $line"$'\n'
  new_lines+=("$tool@$line")
  bumps+=("$tool to $line")
  use_args+=("$tool@$line")
  # mise use writes only the versions it is given, so keep the older ones of a list
  if [ ${#requested[@]} -gt 1 ]; then
    for version in "${requested[@]}"; do
      use_args+=("$tool@$version")
    done
  fi
done < <(mise ls --current --json | jq -r 'keys[]')

if [ ${#new_lines[@]} -eq 0 ]; then
  print_success "No new versions past the pins."
  exit 0
fi

subject=$(printf '%s, ' "${bumps[@]}")
subject="chore(mise): bump ${subject%, }"
reinstall=""
cleanup=""
# pipx venvs stay on the old Python minor until reinstalled
if [[ " ${new_lines[*]}" == *" python@"* ]]; then
  cleanup=" && mise prune python"
  pipx_tools=$(mise ls --current --json | jq -r '[keys[] | select(startswith("pipx:"))] | join(" ")')
  [ -n "$pipx_tools" ] && reinstall=" && mise install -f $pipx_tools"
fi
command="cd $REPO_DIR && mise use -g ${use_args[*]}$reinstall && git commit -m '$subject' -- includes/mise/mise.toml && git push$cleanup"
case "$(ask_about_new_lines "$summary" "$command")" in
  "Open in iTerm2")
    open_in_iterm "$command"
    ;;
  "Ignore")
    mkdir -p "$(dirname "$IGNORED_FILE")"
    printf '%s\n' "${new_lines[@]}" >> "$IGNORED_FILE"
    print_log "Ignored ${new_lines[*]}."
    ;;
esac

print_success "mise upgrade completed."

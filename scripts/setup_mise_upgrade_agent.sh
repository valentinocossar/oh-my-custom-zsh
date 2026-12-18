#!/bin/bash

set -e

source "$(dirname "$0")/utils.sh"

LABEL="com.oh-my-custom-zsh.mise-upgrade"
PLIST_FILE="$HOME/Library/LaunchAgents/$LABEL.plist"
LOG_FILE="$HOME/Library/Logs/mise-upgrade.log"
RUN_HOUR=21
RUN_MINUTE=0
# launchd weekday numbers, 0 or 7 being Sunday; empty runs every day
RUN_WEEKDAYS=""

print_step "Setup daily mise upgrade..."

if ! command -v mise >/dev/null 2>&1; then
  print_warn "Mise not installed, skipping daily upgrade."
  exit 0
fi

script_file="$(cd "$(dirname "$0")" && pwd)/run_mise_upgrade.sh"
# launchd starts jobs with a bare PATH, without mise or jq
path_env="$(dirname "$(command -v mise)"):/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin"

mkdir -p "$(dirname "$PLIST_FILE")" "$(dirname "$LOG_FILE")"

calendar_interval() {
  printf '    <dict>\n'
  [ -n "$1" ] && printf '      <key>Weekday</key>\n      <integer>%s</integer>\n' "$1"
  printf '      <key>Hour</key>\n      <integer>%s</integer>\n' "$RUN_HOUR"
  printf '      <key>Minute</key>\n      <integer>%s</integer>\n' "$RUN_MINUTE"
  printf '    </dict>\n'
}

intervals=""
if [ -z "$RUN_WEEKDAYS" ]; then
  intervals=$(calendar_interval "")$'\n'
fi
for weekday in $RUN_WEEKDAYS; do
  intervals+=$(calendar_interval "$weekday")$'\n'
done

# Times follow the Mac's local time, time zone and DST included
cat > "$PLIST_FILE" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>Label</key>
  <string>$LABEL</string>
  <key>ProgramArguments</key>
  <array>
    <string>/bin/bash</string>
    <string>$script_file</string>
  </array>
  <key>EnvironmentVariables</key>
  <dict>
    <key>PATH</key>
    <string>$path_env</string>
  </dict>
  <key>StartCalendarInterval</key>
  <array>
$intervals  </array>
  <key>StandardOutPath</key>
  <string>$LOG_FILE</string>
  <key>StandardErrorPath</key>
  <string>$LOG_FILE</string>
</dict>
</plist>
EOF

# Reload so a changed plist takes effect
launchctl bootout "gui/$(id -u)/$LABEL" 2>/dev/null || true
launchctl bootstrap "gui/$(id -u)" "$PLIST_FILE"

print_success "mise upgrade scheduled at $RUN_HOUR:$(printf %02d "$RUN_MINUTE"), logging to $LOG_FILE."

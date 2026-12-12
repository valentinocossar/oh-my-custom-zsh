#!/bin/bash

set -e

# Source utility functions
source "$(dirname "$0")/utils.sh"

BACKUP_ROOT="$HOME/Library/Mobile Documents/com~apple~CloudDocs"
BACKUP_DIR="$BACKUP_ROOT/Apps Config/TablePro/Data"
DATA_DIR="$HOME/Library/Application Support/TablePro"

print_step "Setup TablePro backup..."

if [ ! -d "$BACKUP_ROOT" ]; then
  print_warn "$BACKUP_ROOT not found, skipping TablePro backup."
  exit 0
fi

if [ -L "$DATA_DIR" ]; then
  if [ "$(readlink "$DATA_DIR")" = "$BACKUP_DIR" ]; then
    print_success "TablePro data already linked to $BACKUP_DIR."
    exit 0
  fi
  print_warn "$DATA_DIR already links to $(readlink "$DATA_DIR"), leaving it alone."
  exit 0
fi

mkdir -p "$BACKUP_DIR"

# Move existing local data into the backup, keeping a dated local copy in case the sync goes wrong
if [ -d "$DATA_DIR" ]; then
  if pgrep -xq TablePro; then
    print_warn "TablePro is running: quit it and re-run this script."
    exit 0
  fi
  if [ -e "$BACKUP_DIR/connections.json" ]; then
    print_warn "Both $DATA_DIR and $BACKUP_DIR hold TablePro data: keep one and re-run this script."
    exit 0
  fi
  print_log "Copying local TablePro data into $BACKUP_DIR..."
  ditto "$DATA_DIR" "$BACKUP_DIR"
  local_copy="$DATA_DIR.pre-backup-$(date +%Y%m%d%H%M%S)"
  /bin/mv "$DATA_DIR" "$local_copy"
  print_log "Local data kept in $local_copy, delete it once TablePro works."
fi

print_log "Creating symbolic link for TablePro data..."
/bin/ln -s "$BACKUP_DIR" "$DATA_DIR"

print_success "TablePro data linked to $BACKUP_DIR."

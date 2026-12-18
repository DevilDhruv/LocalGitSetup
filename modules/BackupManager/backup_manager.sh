#!/usr/bin/env bash
# LocalGitSetup - Safe Configuration Backup & Rollback Manager
# NEVER copies private SSH keys into backups or logs.

lgs_create_backup() {
  local root_dir="$1"
  local label="${2:-config-backup}"
  local repo_dir="${3:-}"
  local ts
  ts="$(date '+%Y-%m-%d-%H-%M-%S')"
  local bdir="$root_dir/backups/backup-${ts}-${label}"
  mkdir -p "$bdir"
  chmod 700 "$bdir" 2>/dev/null || true

  if [ -f "$HOME/.gitconfig" ]; then
    cp "$HOME/.gitconfig" "$bdir/global.gitconfig.bak"
    chmod 600 "$bdir/global.gitconfig.bak" 2>/dev/null || true
  fi
  if [ -n "$repo_dir" ] && [ -f "$repo_dir/.git/config" ]; then
    cp "$repo_dir/.git/config" "$bdir/local.gitconfig.bak"
    chmod 600 "$bdir/local.gitconfig.bak" 2>/dev/null || true
    printf '%s\n' "$repo_dir" > "$bdir/repo_path.txt"
  fi
  # Only backup SSH config text file (NEVER private keys id_*!)
  if [ -f "$HOME/.ssh/config" ]; then
    cp "$HOME/.ssh/config" "$bdir/ssh_config.bak"
    chmod 600 "$bdir/ssh_config.bak" 2>/dev/null || true
  fi

  printf '{"backup_id":"%s","created_at":"%s","label":"%s"}\n' \
    "$(basename "$bdir")" "$ts" "$label" > "$bdir/metadata.json"
  lgs_log_action "BackupCreate" "$bdir" "SUCCESS" "true" "Saved original config state"
  printf '%s' "$bdir"
}

lgs_restore_backup() {
  local root_dir="$1"
  local bdir="$2"
  local dry_run="${3:-0}"

  if [ ! -d "$bdir" ] || [ ! -f "$bdir/metadata.json" ]; then
    ui_fail "Invalid or missing backup directory: $bdir"
    return 1
  fi

  if [ -f "$bdir/global.gitconfig.bak" ]; then
    if [ "$dry_run" -eq 1 ]; then
      ui_info "[DRY-RUN] Would restore $bdir/global.gitconfig.bak -> $HOME/.gitconfig"
    else
      cp "$bdir/global.gitconfig.bak" "$HOME/.gitconfig"
      ui_ok "Restored global Git configuration (~/.gitconfig)."
    fi
  fi

  if [ -f "$bdir/local.gitconfig.bak" ] && [ -f "$bdir/repo_path.txt" ]; then
    local rpath
    rpath="$(cat "$bdir/repo_path.txt")"
    if [ -d "$rpath/.git" ]; then
      if [ "$dry_run" -eq 1 ]; then
        ui_info "[DRY-RUN] Would restore $bdir/local.gitconfig.bak -> $rpath/.git/config"
      else
        cp "$bdir/local.gitconfig.bak" "$rpath/.git/config"
        ui_ok "Restored local repository Git config ($rpath/.git/config)."
      fi
    fi
  fi

  if [ -f "$bdir/ssh_config.bak" ]; then
    if [ "$dry_run" -eq 1 ]; then
      ui_info "[DRY-RUN] Would restore $bdir/ssh_config.bak -> $HOME/.ssh/config"
    else
      mkdir -p "$HOME/.ssh"
      cp "$bdir/ssh_config.bak" "$HOME/.ssh/config"
      chmod 600 "$HOME/.ssh/config" 2>/dev/null || true
      ui_ok "Restored SSH client config (~/.ssh/config)."
    fi
  fi

  ui_info "Note: External GitHub actions (created repositories, pushed commits) cannot be undone by local config rollback."
  lgs_log_action "BackupRestore" "$bdir" "SUCCESS" "true" "dry_run=$dry_run"
}

lgs_restore_wizard() {
  local root_dir="$1"
  local dry_run="${2:-0}"
  local bbase="$root_dir/backups"
  local count=0
  local list=""
  if [ -d "$bbase" ]; then
    list="$(find "$bbase" -mindepth 1 -maxdepth 1 -type d -name 'backup-*' | sort -r)"
  fi
  if [ -z "$list" ]; then
    ui_warn "No backups found in $bbase."
    return 0
  fi
  printf '\nAvailable configuration backups:\n'
  local i=1
  while IFS= read -r d; do
    [ -z "$d" ] && continue
    printf '  %d. %s\n' "$i" "$(basename "$d")"
    i=$((i+1))
  done <<< "$list"
  printf '  0. Cancel\nSelect backup to restore: '
  local pick=""
  read -r pick || true
  [ -z "$pick" ] || [ "$pick" = "0" ] && return 0
  local chosen
  chosen="$(printf '%s\n' "$list" | sed -n "${pick}p")"
  if [ -z "$chosen" ]; then
    ui_warn "Invalid selection."
    return 1
  fi
  if ui_confirm "Restore configuration from $(basename "$chosen")? (Newer manual edits may be overwritten)" "N"; then
    lgs_restore_backup "$root_dir" "$chosen" "$dry_run"
  fi
}

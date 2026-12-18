#!/usr/bin/env bash
# LocalGitSetup - Safe HTTPS & Git Credential Helper Manager

lgs_credential_wizard() {
  local root_dir="$1"
  local os_type="$2"
  local dry_run="${3:-0}"

  printf '\n=== HTTPS & GIT CREDENTIAL MANAGER ===\n'
  local cur_helper
  cur_helper="$(git config --global --get credential.helper 2>/dev/null || echo '<unset>')"
  echo "Current global credential.helper: $cur_helper"
  echo ""
  echo "Recommended secure storage by OS (never plaintext):"
  echo "  * Windows : Git Credential Manager (manager)"
  echo "  * macOS   : osxkeychain or Git Credential Manager"
  echo "  * Linux   : Git Credential Manager, libsecret, or GitHub CLI (gh auth setup-git)"
  echo ""
  echo "1. Configure GitHub CLI as Git credential helper (gh auth setup-git)"
  echo "2. Configure macOS Keychain helper (osxkeychain)"
  echo "3. Reset / unset global credential.helper (requires re-authentication)"
  echo "0. Return"
  printf 'Select: '
  local ch=""
  read -r ch || true

  case "$ch" in
    1)
      if ! command -v gh >/dev/null 2>&1; then ui_fail "Install GitHub CLI first."; return 1; fi
      if ui_confirm "Run 'gh auth setup-git'?" "Y"; then
        [ "$dry_run" -eq 0 ] && lgs_create_backup "$root_dir" "cred-helper" >/dev/null
        [ "$dry_run" -eq 1 ] && ui_info "[DRY-RUN] gh auth setup-git" || gh auth setup-git
        ui_ok "GitHub CLI credential helper configured."
        lgs_log_action "CredentialHelper" "gh" "SUCCESS" "true" "dry_run=$dry_run"
      fi
      ;;
    2)
      if [ "$os_type" != "macos" ]; then ui_warn "osxkeychain is only available on macOS."; return 0; fi
      if ui_confirm "Set global credential.helper to osxkeychain?" "Y"; then
        [ "$dry_run" -eq 0 ] && lgs_create_backup "$root_dir" "cred-helper" >/dev/null
        [ "$dry_run" -eq 1 ] && ui_info "[DRY-RUN] git config --global credential.helper osxkeychain" || git config --global credential.helper osxkeychain
        ui_ok "Configured osxkeychain."
      fi
      ;;
    3)
      ui_warn "Removing credential.helper means Git may prompt you to authenticate again on your next push/pull."
      if ui_confirm "Unset global credential.helper?" "N"; then
        [ "$dry_run" -eq 0 ] && lgs_create_backup "$root_dir" "cred-helper-unset" >/dev/null
        [ "$dry_run" -eq 1 ] && ui_info "[DRY-RUN] git config --global --unset credential.helper" || git config --global --unset credential.helper || true
        ui_ok "Global credential.helper unset."
      fi
      ;;
  esac
}

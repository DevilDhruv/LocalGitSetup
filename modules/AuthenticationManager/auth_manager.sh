#!/usr/bin/env bash
# LocalGitSetup - GitHub CLI Authentication Manager (never handles passwords or raw tokens)

lgs_auth_wizard() {
  local dry_run="${1:-0}"
  if ! command -v gh >/dev/null 2>&1; then
    ui_fail "GitHub CLI (gh) is not installed. Run Option 2 first."
    return 1
  fi

  printf '\n=== CONNECT GITHUB ACCOUNT ===\n'
  if gh auth status >/dev/null 2>&1; then
    ui_ok "Already authenticated with GitHub CLI:"
    gh auth status || true
    echo ""
    echo "1. Keep current authentication"
    echo "2. Re-authenticate / add another account (gh auth login)"
    echo "3. Log out of GitHub CLI (gh auth logout)"
    printf 'Select [1-3, default 1]: '
    local ch=""
    read -r ch || true
    case "${ch:-1}" in
      1) return 0 ;;
      3)
        ui_warn "Logging out removes your GitHub CLI session; you will need to authenticate again before pushing/cloning private repos."
        if ui_confirm "Proceed with gh auth logout?" "N"; then
          [ "$dry_run" -eq 1 ] && ui_info "[DRY-RUN] gh auth logout" || gh auth logout
          lgs_log_action "GitHubAuth" "gh" "LOGGED_OUT" "true" "dry_run=$dry_run"
        fi
        return 0
        ;;
    esac
  fi

  echo "Select authentication protocol:"
  echo "  1. HTTPS (recommended for most users; works behind firewalls)"
  echo "  2. SSH   (uses Ed25519 key pair in ~/.ssh)"
  printf 'Protocol [1/2, default 1]: '
  local pchoice=""
  read -r pchoice || true
  local proto="https"
  [ "$pchoice" = "2" ] && proto="ssh"

  printf 'GitHub host [default: github.com]: '
  local host=""
  read -r host || true
  host="${host:-github.com}"

  ui_info "Launching official 'gh auth login' (browser / device-code flow). LocalGitSetup never sees your credentials."
  if [ "$dry_run" -eq 1 ]; then
    ui_info "[DRY-RUN] Would run: gh auth login --hostname \"$host\" --git-protocol \"$proto\" --web"
    return 0
  fi

  gh auth login --hostname "$host" --git-protocol "$proto" --web
  if gh auth status --hostname "$host"; then
    ui_ok "GitHub authentication verified for $host."
    lgs_log_action "GitHubAuth" "$host" "AUTHENTICATED" "true" "protocol=$proto"
  else
    ui_fail "Authentication verification failed."
    lgs_log_action "GitHubAuth" "$host" "FAILED" "true" "protocol=$proto"
    return 1
  fi
}

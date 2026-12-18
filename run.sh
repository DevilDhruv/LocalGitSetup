#!/usr/bin/env bash
# LocalGitSetup v1.0.0 — Cross-Platform Git & GitHub Setup Assistant (Linux & macOS)
set -euo pipefail

# Locate project root safely even when invoked from another working directory
SOURCE_PATH="${BASH_SOURCE[0]}"
while [ -L "$SOURCE_PATH" ]; do
  DIR_TMP="$(cd -P "$(dirname "$SOURCE_PATH")" && pwd)"
  SOURCE_PATH="$(readlink "$SOURCE_PATH")"
  case "$SOURCE_PATH" in
    /*) ;;
    *) SOURCE_PATH="$DIR_TMP/$SOURCE_PATH" ;;
  esac
done
LGS_ROOT="$(cd -P "$(dirname "$SOURCE_PATH")" && pwd)"
LGS_VERSION="1.0.0"

# Load modular libraries
. "$LGS_ROOT/modules/Logger/logger.sh"
. "$LGS_ROOT/modules/UI/ui.sh"
. "$LGS_ROOT/modules/Validator/validator.sh"
. "$LGS_ROOT/modules/Validator/diagnostics.sh"
. "$LGS_ROOT/modules/SystemDetector/system_detector.sh"
. "$LGS_ROOT/modules/PackageManagerDetector/pkg_detector.sh"
. "$LGS_ROOT/modules/GitDetector/git_detector.sh"
. "$LGS_ROOT/modules/GitHubCliDetector/gh_detector.sh"
. "$LGS_ROOT/modules/BackupManager/backup_manager.sh"
. "$LGS_ROOT/modules/Installer/installer.sh"
. "$LGS_ROOT/modules/GitConfigurator/git_configurator.sh"
. "$LGS_ROOT/modules/AuthenticationManager/auth_manager.sh"
. "$LGS_ROOT/modules/SSHManager/ssh_manager.sh"
. "$LGS_ROOT/modules/GPGManager/gpg_manager.sh"
. "$LGS_ROOT/modules/CredentialManager/credential_manager.sh"
. "$LGS_ROOT/modules/RepositoryManager/repo_manager.sh"
. "$LGS_ROOT/modules/GitWorkflowManager/workflow_manager.sh"

LGS_DRY_RUN=0
LGS_NON_INTERACTIVE=0
ACTION=""

show_help() {
  cat <<'EOF'
LocalGitSetup v1.0.0 — Cross-Platform Git & GitHub Setup Assistant

Usage: ./run.sh [options]
  --scan             Read-only system, Git, and GitHub CLI scan
  --install-git      Install Git via native package manager
  --install-gh       Install GitHub CLI (gh)
  --configure-git    Launch Git identity configuration wizard
  --auth             Connect GitHub account via gh auth login
  --clone            Clone a GitHub repository
  --create-repo      Create a new GitHub repository
  --connect          Connect an existing local project to GitHub
  --diagnostics      Run full Git & GitHub diagnostics
  --restore          Restore a previous configuration backup
  --dry-run          Preview planned operations without modifying the system
  --non-interactive  Avoid interactive pauses (for automation/tests)
  --version          Display version
  -h, --help         Display this help message
EOF
}

while [ $# -gt 0 ]; do
  case "$1" in
    --scan|-Scan)                 ACTION="scan" ;;
    --install-git|-InstallGit)    ACTION="install-git" ;;
    --install-gh|-InstallGH)      ACTION="install-gh" ;;
    --configure-git|-ConfigureGit) ACTION="configure-git" ;;
    --auth|-Auth)                 ACTION="auth" ;;
    --clone|-Clone)               ACTION="clone" ;;
    --create-repo|-CreateRepo)    ACTION="create-repo" ;;
    --connect|-Connect)           ACTION="connect" ;;
    --diagnostics|-Diagnostics)   ACTION="diagnostics" ;;
    --restore|-Restore)           ACTION="restore" ;;
    --dry-run|-DryRun)            LGS_DRY_RUN=1 ;;
    --non-interactive)            LGS_NON_INTERACTIVE=1 ;;
    --version|-Version)           echo "LocalGitSetup $LGS_VERSION"; exit 0 ;;
    -h|--help|-Help)              show_help; exit 0 ;;
    *) echo "[ERROR] Unknown option: $1" >&2; show_help; exit 1 ;;
  esac
  shift
done

lgs_init_session "$LGS_ROOT"

# Refresh system status snapshot
SYS_OS="" SYS_DISTRO="" SYS_ARCH="" SYS_PKGS=""
GIT_INST="" GIT_VER="" GIT_PTH="" GIT_UNAME="" GIT_UMAIL="" GIT_BR=""
GH_INST="" GH_VER="" GH_AUTH="" SSH_CNT=0

refresh_status() {
  local sys_out git_out gh_out
  sys_out="$(lgs_detect_system "$LGS_ROOT")"
  SYS_OS="$(printf '%s\n' "$sys_out" | grep '^OS=' | cut -d= -f2-)"
  SYS_DISTRO="$(printf '%s\n' "$sys_out" | grep '^DISTRO_NAME=' | cut -d= -f2-)"
  SYS_ARCH="$(printf '%s\n' "$sys_out" | grep '^ARCH=' | cut -d= -f2-)"
  SYS_PKGS="$(printf '%s\n' "$sys_out" | grep '^PACKAGE_MANAGERS=' | cut -d= -f2-)"

  git_out="$(lgs_detect_git)"
  GIT_INST="$(printf '%s\n' "$git_out" | grep '^GIT_INSTALLED=' | cut -d= -f2-)"
  GIT_VER="$(printf '%s\n' "$git_out" | grep '^GIT_VERSION=' | cut -d= -f2-)"
  GIT_PTH="$(printf '%s\n' "$git_out" | grep '^GIT_PATH=' | cut -d= -f2-)"
  GIT_UNAME="$(printf '%s\n' "$git_out" | grep '^GIT_USER_NAME=' | cut -d= -f2-)"
  GIT_UMAIL="$(printf '%s\n' "$git_out" | grep '^GIT_USER_EMAIL=' | cut -d= -f2-)"
  GIT_BR="$(printf '%s\n' "$git_out" | grep '^GIT_DEFAULT_BRANCH=' | cut -d= -f2-)"

  gh_out="$(lgs_detect_gh)"
  GH_INST="$(printf '%s\n' "$gh_out" | grep '^GH_INSTALLED=' | cut -d= -f2-)"
  GH_VER="$(printf '%s\n' "$gh_out" | grep '^GH_VERSION=' | cut -d= -f2-)"
  GH_AUTH="$(printf '%s\n' "$gh_out" | grep '^GH_AUTHENTICATED=' | cut -d= -f2-)"

  SSH_CNT=0
  if [ -d "$HOME/.ssh" ]; then
    SSH_CNT="$(find "$HOME/.ssh" -maxdepth 1 -name '*.pub' 2>/dev/null | wc -l | tr -d ' ')"
  fi

  # Write structured JSON status files into session log directory
  printf '{"os":"%s","distro":"%s","arch":"%s","package_managers":"%s"}\n' \
    "$(lgs_json_escape "$SYS_OS")" "$(lgs_json_escape "$SYS_DISTRO")" "$(lgs_json_escape "$SYS_ARCH")" "$(lgs_json_escape "$SYS_PKGS")" \
    > "$LGS_SESSION_DIR/system-info.json"
  printf '{"installed":%s,"version":"%s","path":"%s","user_name":"%s","user_email":"%s","default_branch":"%s"}\n' \
    "$GIT_INST" "$(lgs_json_escape "$GIT_VER")" "$(lgs_json_escape "$GIT_PTH")" \
    "$(lgs_json_escape "$GIT_UNAME")" "$(lgs_json_escape "$GIT_UMAIL")" "$(lgs_json_escape "$GIT_BR")" \
    > "$LGS_SESSION_DIR/git-status.json"
  printf '{"installed":%s,"version":"%s","authenticated":%s}\n' \
    "$GH_INST" "$(lgs_json_escape "$GH_VER")" "$GH_AUTH" \
    > "$LGS_SESSION_DIR/gh-status.json"

  lgs_write_summary "$SYS_DISTRO ($SYS_ARCH)" "$GIT_VER" "$GH_VER"
}

show_dashboard() {
  refresh_status
  printf '\n=============================================\n'
  printf '  LOCAL GIT SETUP v%s' "$LGS_VERSION"
  [ "$LGS_DRY_RUN" -eq 1 ] && printf '  [DRY-RUN]'
  printf '\n=============================================\n'
  printf 'Detected OS : %s (%s)\n' "$SYS_DISTRO" "$SYS_ARCH"
  printf 'Pkg Managers: %s\n\n' "$SYS_PKGS"
  printf 'System Status:\n'
  [ "$GIT_INST" = "true" ] && ui_ok "Git installed ($GIT_VER)" || ui_fail "Git missing"
  [ "$GH_INST"  = "true" ] && ui_ok "GitHub CLI installed ($GH_VER)" || ui_fail "GitHub CLI missing"
  [ -n "$GIT_UNAME" ]      && ui_ok "Git username configured ($GIT_UNAME)" || ui_fail "Git username missing"
  [ -n "$GIT_UMAIL" ]      && ui_ok "Git email configured ($GIT_UMAIL)" || ui_fail "Git email missing"
  [ "$GH_AUTH"  = "true" ] && ui_ok "GitHub CLI authenticated" || ui_fail "GitHub authentication incomplete"
  [ "$SSH_CNT" -gt 0 ]     && ui_ok "SSH public key(s) detected ($SSH_CNT)" || ui_info "No SSH keys detected (optional)"
}

# Handle direct CLI actions
if [ -n "$ACTION" ]; then
  refresh_status
  case "$ACTION" in
    scan)          show_dashboard; printf '\nSession report saved to: %s\n' "$LGS_SESSION_DIR" ;;
    install-git)   lgs_install_tool "$LGS_ROOT" "$SYS_OS" "git" "$LGS_DRY_RUN" ;;
    install-gh)    lgs_install_tool "$LGS_ROOT" "$SYS_OS" "gh" "$LGS_DRY_RUN" ;;
    configure-git) lgs_configure_git_wizard "$LGS_ROOT" "$SYS_OS" "$LGS_DRY_RUN" ;;
    auth)          lgs_auth_wizard "$LGS_DRY_RUN" ;;
    clone)         lgs_clone_wizard "$LGS_DRY_RUN" ;;
    create-repo)   lgs_create_repo_wizard "$LGS_DRY_RUN" ;;
    connect)       lgs_connect_existing_wizard "$LGS_ROOT" "$LGS_DRY_RUN" ;;
    diagnostics)   lgs_run_diagnostics "$PWD" ;;
    restore)       lgs_restore_wizard "$LGS_ROOT" "$LGS_DRY_RUN" ;;
  esac
  exit 0
fi

# Main 15-option Interactive Loop
while true; do
  show_dashboard
  cat <<'EOF'

MAIN MENU
 1. Install Git
 2. Install GitHub CLI
 3. Configure Git identity
 4. Connect GitHub account
 5. Set up SSH authentication
 6. Set up HTTPS authentication
 7. Connect an existing local project to GitHub
 8. Clone a GitHub repository
 9. Create a new GitHub repository
10. Manage Git credentials
11. Git workflow helper
12. Diagnose Git problems
13. View configuration and setup report
14. Restore previous configuration
15. Exit
EOF
  printf '\nSelect an option [1-15]: '
  choice=""
  read -r choice || break
  case "$choice" in
    1)  lgs_install_tool "$LGS_ROOT" "$SYS_OS" "git" "$LGS_DRY_RUN"; ui_pause ;;
    2)  lgs_install_tool "$LGS_ROOT" "$SYS_OS" "gh" "$LGS_DRY_RUN"; ui_pause ;;
    3)  lgs_configure_git_wizard "$LGS_ROOT" "$SYS_OS" "$LGS_DRY_RUN"; ui_pause ;;
    4)  lgs_auth_wizard "$LGS_DRY_RUN"; ui_pause ;;
    5)  lgs_ssh_wizard "$LGS_ROOT" "$LGS_DRY_RUN"; ui_pause ;;
    6)  lgs_credential_wizard "$LGS_ROOT" "$SYS_OS" "$LGS_DRY_RUN"; ui_pause ;;
    7)  lgs_connect_existing_wizard "$LGS_ROOT" "$LGS_DRY_RUN"; ui_pause ;;
    8)  lgs_clone_wizard "$LGS_DRY_RUN"; ui_pause ;;
    9)  lgs_create_repo_wizard "$LGS_DRY_RUN"; ui_pause ;;
    10) lgs_credential_wizard "$LGS_ROOT" "$SYS_OS" "$LGS_DRY_RUN"; ui_pause ;;
    11) lgs_workflow_menu "$LGS_DRY_RUN" ;;
    12) lgs_run_diagnostics "$PWD"; ui_pause ;;
    13)
      printf '\n=== CONFIGURATION & SESSION REPORT ===\n'
      cat "$LGS_SESSION_DIR/summary.txt"
      echo ""
      if command -v git >/dev/null 2>&1; then
        echo "Current global Git config (git config --global --list):"
        git config --global --list 2>/dev/null | sed 's/^/  /' || true
      fi
      lgs_gpg_status
      ui_pause
      ;;
    14) lgs_restore_wizard "$LGS_ROOT" "$LGS_DRY_RUN"; ui_pause ;;
    15|0) echo "Goodbye! Session logs saved in: $LGS_SESSION_DIR"; exit 0 ;;
    *) ui_warn "Invalid selection. Enter a number from 1 to 15." ;;
  esac
done

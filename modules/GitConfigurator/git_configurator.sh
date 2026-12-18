#!/usr/bin/env bash
# LocalGitSetup - Guided Git Identity & Preferences Wizard

lgs_configure_git_wizard() {
  local root_dir="$1"
  local os_type="$2"
  local dry_run="${3:-0}"

  if ! command -v git >/dev/null 2>&1; then
    ui_fail "Git is not installed yet. Run Option 1 first."
    return 1
  fi

  printf '\n=== GIT IDENTITY CONFIGURATION ===\n'
  echo "Scope options:"
  echo "  1. Global (--global) — applies to all repositories on this machine."
  echo "  2. Local  (--local)  — applies only to the current Git repository."
  printf 'Choose scope [1/2, default 1]: '
  local sc_pick=""
  read -r sc_pick || true
  local scope="--global"
  if [ "$sc_pick" = "2" ]; then
    if ! git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
      ui_fail "Current folder is not a Git repository; cannot set --local config."
      return 1
    fi
    scope="--local"
  fi

  local cur_name cur_email cur_branch cur_editor
  cur_name="$(git config "$scope" --get user.name 2>/dev/null || true)"
  cur_email="$(git config "$scope" --get user.email 2>/dev/null || true)"
  cur_branch="$(git config "$scope" --get init.defaultBranch 2>/dev/null || true)"
  cur_editor="$(git config "$scope" --get core.editor 2>/dev/null || true)"

  echo ""
  echo "Current ($scope) settings:"
  echo "  user.name          : ${cur_name:-<unset>}"
  echo "  user.email         : ${cur_email:-<unset>}"
  echo "  init.defaultBranch : ${cur_branch:-<unset>}"
  echo "  core.editor        : ${cur_editor:-<unset>}"
  echo ""
  echo "Note: Git user.name is your commit display name (it does not need to match your GitHub handle)."

  printf 'Git user.name [%s]: ' "${cur_name:-keep}"
  local new_name=""
  read -r new_name || true
  [ -z "$new_name" ] && new_name="$cur_name"

  printf 'Git user.email [%s]: ' "${cur_email:-keep}"
  local new_email=""
  read -r new_email || true
  [ -z "$new_email" ] && new_email="$cur_email"
  if [ -n "$new_email" ] && ! lgs_validate_email "$new_email"; then
    ui_fail "Invalid email format: $new_email"
    return 1
  fi

  printf 'Default branch name [%s]: ' "${cur_branch:-main}"
  local new_branch=""
  read -r new_branch || true
  [ -z "$new_branch" ] && new_branch="${cur_branch:-main}"
  if ! lgs_validate_branch_name "$new_branch"; then
    ui_fail "Invalid branch name: $new_branch"
    return 1
  fi

  printf 'Preferred editor (e.g. "code --wait", nano, vim) [%s]: ' "${cur_editor:-keep}"
  local new_editor=""
  read -r new_editor || true
  [ -z "$new_editor" ] && new_editor="$cur_editor"

  echo ""
  echo "Summary of changes ($scope):"
  echo "  user.name          = $new_name"
  echo "  user.email         = $new_email"
  echo "  init.defaultBranch = $new_branch"
  [ -n "$new_editor" ] && echo "  core.editor        = $new_editor"

  if ! ui_confirm "Apply these Git settings?" "Y"; then
    ui_info "Cancelled without modifying Git configuration."
    return 0
  fi

  if [ "$dry_run" -eq 0 ]; then
    lgs_create_backup "$root_dir" "git-config" "$PWD" >/dev/null
  fi

  local cfg_script="$root_dir/scripts/linux/configure-git.sh"
  [ "$os_type" = "macos" ] && cfg_script="$root_dir/scripts/macos/configure-git.sh"
  bash "$cfg_script" "$scope" "$new_name" "$new_email" "$new_branch" "$new_editor" "$dry_run"
  ui_ok "Git configuration updated ($scope)."
  lgs_log_action "ConfigureGit" "$scope" "SUCCESS" "true" "branch=$new_branch dry_run=$dry_run"
}

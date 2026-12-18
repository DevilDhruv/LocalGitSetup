#!/usr/bin/env bash
# LocalGitSetup - Unified Git & GitHub CLI Installer Router

lgs_install_tool() {
  local root_dir="$1"
  local os_type="$2"
  local tool="$3"   # git | gh
  local dry_run="${4:-0}"

  local script_path=""
  if [ "$os_type" = "macos" ]; then
    script_path="$root_dir/scripts/macos/install-${tool}.sh"
  elif [ "$os_type" = "linux" ]; then
    script_path="$root_dir/scripts/linux/install-${tool}.sh"
  else
    ui_fail "Unsupported OS for Unix installer: $os_type"
    return 1
  fi

  local flags=""
  [ "$dry_run" -eq 1 ] && flags="--dry-run"
  if [ -n "$flags" ]; then
    bash "$script_path" "$flags"
  else
    bash "$script_path"
  fi
  lgs_log_action "InstallTool" "$tool" "COMPLETED" "true" "os=$os_type dry_run=$dry_run"
}

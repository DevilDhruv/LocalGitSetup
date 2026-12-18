#!/usr/bin/env bash
# LocalGitSetup - Clean Terminal UI Helpers (Bash 3.2+ compatible)

if [ -t 1 ]; then
  UI_RESET='\033[0m'
  UI_BOLD='\033[1m'
  UI_GREEN='\033[0;32m'
  UI_RED='\033[0;31m'
  UI_YELLOW='\033[0;33m'
  UI_CYAN='\033[0;36m'
else
  UI_RESET=''
  UI_BOLD=''
  UI_GREEN=''
  UI_RED=''
  UI_YELLOW=''
  UI_CYAN=''
fi

ui_ok()   { printf '%b[✓]%b %s\n' "$UI_GREEN"  "$UI_RESET" "$*"; }
ui_fail() { printf '%b[✗]%b %s\n' "$UI_RED"    "$UI_RESET" "$*"; }
ui_warn() { printf '%b[!]%b %s\n' "$UI_YELLOW" "$UI_RESET" "$*"; }
ui_info() { printf '%b[i]%b %s\n' "$UI_CYAN"   "$UI_RESET" "$*"; }

ui_confirm() {
  local prompt="$1"
  local default="${2:-N}"
  if [ "${LGS_NON_INTERACTIVE:-0}" -eq 1 ]; then
    [ "$default" = "Y" ] && return 0 || return 1
  fi
  local suffix="[y/N]"
  [ "$default" = "Y" ] && suffix="[Y/n]"
  printf '%s %s: ' "$prompt" "$suffix"
  local reply=""
  read -r reply || true
  if [ -z "$reply" ]; then
    [ "$default" = "Y" ] && return 0 || return 1
  fi
  case "$reply" in
    y|Y|yes|YES) return 0 ;;
    *) return 1 ;;
  esac
}

ui_pause() {
  if [ "${LGS_NON_INTERACTIVE:-0}" -eq 0 ] && [ -t 0 ]; then
    printf '\nPress Enter to continue...'
    read -r _ || true
  fi
}

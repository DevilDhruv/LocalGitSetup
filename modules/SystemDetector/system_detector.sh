#!/usr/bin/env bash
# LocalGitSetup - Cross-Platform OS & Architecture Detector

lgs_detect_system() {
  local root_dir="$1"
  local uname_s
  uname_s="$(uname -s)"
  case "$uname_s" in
    Linux*)
      bash "$root_dir/scripts/linux/detect-environment.sh"
      ;;
    Darwin*)
      bash "$root_dir/scripts/macos/detect-environment.sh"
      ;;
    *)
      printf 'OS=unknown\nDISTRO_ID=unknown\nDISTRO_NAME=%s\nARCH=%s\nHAS_SUDO=no\nPACKAGE_MANAGERS=none\n' \
        "$uname_s" "$(uname -m)"
      ;;
  esac
}

#!/usr/bin/env bash
# LocalGitSetup - Package Manager Detector

lgs_detect_package_managers() {
  local found=""
  for pm in brew apt-get dnf pacman zypper apk; do
    if command -v "$pm" >/dev/null 2>&1; then
      local label="$pm"
      [ "$pm" = "apt-get" ] && label="apt"
      found="${found:+$found,}$label"
    fi
  done
  printf '%s' "${found:-none}"
}

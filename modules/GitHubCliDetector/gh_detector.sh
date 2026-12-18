#!/usr/bin/env bash
# LocalGitSetup - GitHub CLI (gh) Detector (strictly independent from Git)

lgs_detect_gh() {
  local installed="false" version="none" bin_path="none" authed="false"
  if command -v gh >/dev/null 2>&1; then
    bin_path="$(command -v gh)"
    if version="$(gh --version 2>/dev/null | head -n 1)"; then
      installed="true"
      if gh auth status >/dev/null 2>&1; then
        authed="true"
      fi
    fi
  fi
  printf 'GH_INSTALLED=%s\nGH_VERSION=%s\nGH_PATH=%s\nGH_AUTHENTICATED=%s\n' \
    "$installed" "$version" "$bin_path" "$authed"
}

#!/usr/bin/env bash
# LocalGitSetup - Git Installation & Configuration Detector

lgs_detect_git() {
  local installed="false" version="none" bin_path="none"
  local uname_cfg="" email_cfg="" branch_cfg="" helper_cfg=""
  if command -v git >/dev/null 2>&1; then
    bin_path="$(command -v git)"
    if version="$(git --version 2>/dev/null)"; then
      installed="true"
      uname_cfg="$(git config --global --get user.name 2>/dev/null || true)"
      email_cfg="$(git config --global --get user.email 2>/dev/null || true)"
      branch_cfg="$(git config --global --get init.defaultBranch 2>/dev/null || true)"
      helper_cfg="$(git config --global --get credential.helper 2>/dev/null || true)"
    fi
  fi
  printf 'GIT_INSTALLED=%s\nGIT_VERSION=%s\nGIT_PATH=%s\nGIT_USER_NAME=%s\nGIT_USER_EMAIL=%s\nGIT_DEFAULT_BRANCH=%s\nGIT_CREDENTIAL_HELPER=%s\n' \
    "$installed" "$version" "$bin_path" "$uname_cfg" "$email_cfg" "$branch_cfg" "$helper_cfg"
}

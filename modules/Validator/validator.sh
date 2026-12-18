#!/usr/bin/env bash
# LocalGitSetup - Input, Path, URL, and Config Validation

lgs_validate_dir() {
  local dir_path="$1"
  [ -n "$dir_path" ] && [ -d "$dir_path" ]
}

lgs_validate_email() {
  local email="$1"
  printf '%s' "$email" | grep -Eq '^[^[:space:]@]+@[^[:space:]@]+\.[^[:space:]@]+$'
}

lgs_validate_branch_name() {
  local br="$1"
  [ -n "$br" ] && ! printf '%s' "$br" | grep -Eq '(\.\.|[[:space:]~^:?*\[\\]|^/|/$|\.$)'
}

lgs_validate_repo_name() {
  local name="$1"
  printf '%s' "$name" | grep -Eq '^[A-Za-z0-9._-]+$'
}

lgs_validate_remote_url() {
  local url="$1"
  # Reject embedded credentials like https://user:token@github.com/...
  if printf '%s' "$url" | grep -Eq '^https?://[^/@]+:[^/@]+@'; then
    return 1
  fi
  printf '%s' "$url" | grep -Eq '^(https://|git@)[A-Za-z0-9._-]+[:/][A-Za-z0-9._/-]+(\.git)?$'
}

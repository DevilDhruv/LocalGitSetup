#!/usr/bin/env bash
# LocalGitSetup - Optional GPG Commit Signing Helper

lgs_gpg_status() {
  if ! command -v gpg >/dev/null 2>&1; then
    ui_info "GPG not installed (optional — only needed for signed commits)."
    return 0
  fi
  ui_ok "GPG detected: $(gpg --version | head -n 1)"
  gpg --list-secret-keys --keyid-format=long 2>/dev/null | grep -E '^(sec|uid)' || ui_info "No GPG secret signing keys found."
}

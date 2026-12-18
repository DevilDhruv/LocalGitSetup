#!/usr/bin/env bash
# LocalGitSetup - Comprehensive Git & GitHub Diagnostics with Actionable Fixes

lgs_run_diagnostics() {
  local repo_dir="${1:-$PWD}"
  printf '\n=== LOCAL GIT SETUP DIAGNOSTICS ===\n'

  # 1. Git
  if command -v git >/dev/null 2>&1; then
    ui_ok "Git installed: $(git --version) ($(command -v git))"
  else
    ui_fail "Git not found in PATH."
    echo "    Fix: Run Option 1 (Install Git) or restart your terminal if recently installed."
  fi

  # 2. GitHub CLI
  if command -v gh >/dev/null 2>&1; then
    ui_ok "GitHub CLI installed: $(gh --version | head -n 1) ($(command -v gh))"
  else
    ui_fail "GitHub CLI (gh) not found in PATH."
    echo "    Fix: Run Option 2 (Install GitHub CLI). Note: Git and GitHub CLI are separate tools."
  fi

  # 3. Git Identity
  if command -v git >/dev/null 2>&1; then
    local gname gemail gbranch ghelper
    gname="$(git config --global --get user.name 2>/dev/null || true)"
    gemail="$(git config --global --get user.email 2>/dev/null || true)"
    gbranch="$(git config --global --get init.defaultBranch 2>/dev/null || true)"
    ghelper="$(git config --global --get credential.helper 2>/dev/null || true)"
    if [ -n "$gname" ]; then ui_ok "user.name: $gname"; else ui_fail "user.name not set (Fix: Option 3)"; fi
    if [ -n "$gemail" ]; then ui_ok "user.email: $gemail"; else ui_fail "user.email not set (Fix: Option 3)"; fi
    if [ -n "$gbranch" ]; then ui_ok "init.defaultBranch: $gbranch"; else ui_warn "init.defaultBranch not set (recommended: main)"; fi
    if [ -n "$ghelper" ]; then ui_ok "credential.helper: $ghelper"; else ui_warn "No global credential.helper configured (Fix: Option 6/10)"; fi
  fi

  # 4. GitHub Auth
  if command -v gh >/dev/null 2>&1; then
    if gh auth status >/dev/null 2>&1; then
      ui_ok "GitHub CLI authenticated."
    else
      ui_fail "GitHub CLI not authenticated (Fix: Option 4 -> gh auth login)."
    fi
  fi

  # 5. SSH Keys & Agent
  local pub_count=0
  if [ -d "$HOME/.ssh" ]; then
    pub_count="$(find "$HOME/.ssh" -maxdepth 1 -name '*.pub' 2>/dev/null | wc -l | tr -d ' ')"
  fi
  if [ "$pub_count" -gt 0 ]; then
    ui_ok "SSH public key(s) detected: $pub_count in ~/.ssh"
  else
    ui_info "No SSH keys detected in ~/.ssh (optional if using HTTPS)."
  fi
  if [ -n "${SSH_AUTH_SOCK:-}" ]; then
    ui_ok "SSH agent socket detected."
  else
    ui_info "SSH agent not active in current shell."
  fi

  # 6. Network connectivity to GitHub (safe read-only check)
  if command -v curl >/dev/null 2>&1; then
    if curl -fsI --connect-timeout 4 https://github.com >/dev/null 2>&1; then
      ui_ok "Network connectivity to https://github.com OK."
    else
      ui_warn "Could not reach https://github.com (offline, firewall, or proxy)."
    fi
  fi

  # 7. Repository health (if inside a Git repo)
  if command -v git >/dev/null 2>&1 && git -C "$repo_dir" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    ui_ok "Current folder is a valid Git repository: $repo_dir"
    local remotes
    remotes="$(git -C "$repo_dir" remote -v 2>/dev/null || true)"
    if [ -n "$remotes" ]; then
      ui_info "Configured remotes:"
      printf '%s\n' "$remotes" | sed 's/^/    /'
    else
      ui_info "No remotes configured yet in this repository."
    fi
  else
    ui_info "Current directory is not a Git repository (run Option 7 to connect one)."
  fi

  cat <<'EOF'

Common Git Error Quick-Reference:
  * "git is not recognized" / "gh is not recognized" -> Tool missing or terminal needs restart to reload PATH.
  * "Permission denied (publickey)"                  -> Add your ~/.ssh/*.pub key to GitHub Settings -> SSH keys (Option 5).
  * "Authentication failed"                          -> Re-authenticate with `gh auth login` (Option 4); never use account passwords.
  * "Repository not found"                           -> Check spelling, visibility, or active GitHub account (`gh auth status`).
  * "remote origin already exists"                   -> Use Option 7 -> Change existing remote or add another remote name.
  * "fatal: not a git repository"                    -> Navigate into a project folder or run `git init` via Option 7.
  * "src refspec main does not match any"            -> Create at least one commit before pushing (`git add` + `git commit`).
  * "rejected non-fast-forward"                      -> Remote has newer commits; run `git pull` first (never force-push blindly).
  * "detected dubious ownership in repository"       -> Folder owner differs from current user. Inspect ownership before approving `git config --global --add safe.directory`.
EOF
}

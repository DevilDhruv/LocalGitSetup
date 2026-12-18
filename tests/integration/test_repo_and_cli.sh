#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"

TMP_WORK="$(mktemp -d)"
trap 'rm -rf "$TMP_WORK"' EXIT

# 1. Invoke run.sh from an arbitrary working directory
(cd /tmp && bash "$ROOT/run.sh" --version | grep -q 'LocalGitSetup 1.0.0')
(cd /tmp && bash "$ROOT/run.sh" --help | grep -q -- '--dry-run')
(cd /tmp && bash "$ROOT/run.sh" --scan --non-interactive >/dev/null)
(cd /tmp && bash "$ROOT/run.sh" --diagnostics --non-interactive >/dev/null)
(cd /tmp && bash "$ROOT/run.sh" --install-git --dry-run --non-interactive >/dev/null)

# 2. Test repo initialization on a path containing spaces (if git is installed)
if command -v git >/dev/null 2>&1; then
  . "$ROOT/modules/Logger/logger.sh"
  . "$ROOT/modules/UI/ui.sh"
  . "$ROOT/modules/Validator/validator.sh"
  . "$ROOT/modules/RepositoryManager/repo_manager.sh"
  lgs_init_session "$TMP_WORK"

  SPACE_REPO="$TMP_WORK/My Local Project"
  mkdir -p "$SPACE_REPO"
  # Dry run first
  lgs_init_local_repo "$ROOT" "$SPACE_REPO" "main" "Python" 1 1 >/dev/null
  [ ! -d "$SPACE_REPO/.git" ]
  # Real init
  lgs_init_local_repo "$ROOT" "$SPACE_REPO" "main" "Python" 1 0 >/dev/null
  [ -d "$SPACE_REPO/.git" ]
  [ -f "$SPACE_REPO/.gitignore" ]
  [ -f "$SPACE_REPO/README.md" ]

  # Verify remote detection & uncommitted changes detection
  git -C "$SPACE_REPO" remote add origin "https://github.com/example/my-project.git"
  git -C "$SPACE_REPO" remote get-url origin | grep -q 'https://github.com/example/my-project.git'
  [ "$(git -C "$SPACE_REPO" status --porcelain | wc -l | tr -d ' ')" -ge 2 ]
fi

echo "[PASS] integration/test_repo_and_cli.sh"

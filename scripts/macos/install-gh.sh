#!/usr/bin/env bash
# Safe macOS GitHub CLI (gh) installer
set -euo pipefail

DRY_RUN=0
FORCE=0
while [ $# -gt 0 ]; do
  case "$1" in
    --dry-run) DRY_RUN=1 ;;
    --force)   FORCE=1 ;;
  esac
  shift
done

if command -v gh >/dev/null 2>&1 && [ "$FORCE" -eq 0 ]; then
  echo "[OK] GitHub CLI is already installed: $(gh --version | head -n 1)"
  exit 0
fi

if command -v brew >/dev/null 2>&1; then
  if [ "$DRY_RUN" -eq 1 ]; then
    echo "[DRY-RUN] Would run: brew install gh"
  else
    brew install gh
    gh --version | head -n 1
  fi
else
  echo "[WARN] Homebrew is not installed."
  echo "       Install Homebrew from https://brew.sh/ or download the official gh macOS package from https://cli.github.com/"
  exit 2
fi

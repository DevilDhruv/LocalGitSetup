#!/usr/bin/env bash
# Safe macOS Git installer (Homebrew preferred, Apple Command Line Tools fallback)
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

if command -v git >/dev/null 2>&1 && git --version >/dev/null 2>&1 && [ "$FORCE" -eq 0 ]; then
  echo "[OK] Git is already installed: $(git --version)"
  exit 0
fi

if command -v brew >/dev/null 2>&1; then
  if [ "$DRY_RUN" -eq 1 ]; then
    echo "[DRY-RUN] Would run: brew install git"
  else
    brew install git
    git --version
  fi
else
  echo "[INFO] Homebrew not detected. Apple Command Line Tools provides Git on macOS."
  if [ "$DRY_RUN" -eq 1 ]; then
    echo "[DRY-RUN] Would run: xcode-select --install"
  else
    xcode-select --install || true
    echo "[INFO] Follow the macOS prompt to complete Command Line Tools installation, then re-run ./run.sh."
  fi
fi

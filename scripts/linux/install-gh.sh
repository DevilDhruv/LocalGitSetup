#!/usr/bin/env bash
# Safe Linux GitHub CLI (gh) installer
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

SUDO=""
if [ "$(id -u)" -ne 0 ]; then
  if command -v sudo >/dev/null 2>&1; then
    SUDO="sudo"
  else
    echo "[ERROR] Root privileges or 'sudo' are required to install GitHub CLI." >&2
    exit 1
  fi
fi

run_cmd() {
  if [ "$DRY_RUN" -eq 1 ]; then
    echo "[DRY-RUN] Would run: $*"
  else
    "$@"
  fi
}

if command -v apt-get >/dev/null 2>&1; then
  echo "[INFO] Installing GitHub CLI via official APT repository or distro package..."
  if [ "$DRY_RUN" -eq 1 ]; then
    echo "[DRY-RUN] Would configure https://cli.github.com/packages keyring and run: $SUDO apt-get install -y gh"
  else
    run_cmd $SUDO apt-get update
    run_cmd $SUDO apt-get install -y gh || {
      echo "[WARN] 'gh' not found in default apt repos. See https://github.com/cli/cli/blob/trunk/docs/install_linux.md" >&2
      exit 1
    }
  fi
elif command -v dnf >/dev/null 2>&1; then
  run_cmd $SUDO dnf install -y gh
elif command -v pacman >/dev/null 2>&1; then
  run_cmd $SUDO pacman -Sy --noconfirm github-cli
elif command -v zypper >/dev/null 2>&1; then
  run_cmd $SUDO zypper --non-interactive install gh
elif command -v apk >/dev/null 2>&1; then
  run_cmd $SUDO apk add --no-cache github-cli
else
  echo "[ERROR] Unsupported package manager. Install gh from https://cli.github.com/" >&2
  exit 2
fi

if [ "$DRY_RUN" -eq 0 ]; then
  gh --version | head -n 1
fi

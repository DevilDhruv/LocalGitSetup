#!/usr/bin/env bash
# Safe Linux Git installer (supports apt, dnf, pacman, zypper, apk + dry-run)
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

if command -v git >/dev/null 2>&1 && [ "$FORCE" -eq 0 ]; then
  echo "[OK] Git is already installed: $(git --version) ($(command -v git))"
  exit 0
fi

SUDO=""
if [ "$(id -u)" -ne 0 ]; then
  if command -v sudo >/dev/null 2>&1; then
    SUDO="sudo"
  else
    echo "[ERROR] Root privileges or 'sudo' are required to install Git via your system package manager." >&2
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
  run_cmd $SUDO apt-get update
  run_cmd $SUDO apt-get install -y git
elif command -v dnf >/dev/null 2>&1; then
  run_cmd $SUDO dnf install -y git
elif command -v pacman >/dev/null 2>&1; then
  run_cmd $SUDO pacman -Sy --noconfirm git
elif command -v zypper >/dev/null 2>&1; then
  run_cmd $SUDO zypper --non-interactive install git
elif command -v apk >/dev/null 2>&1; then
  run_cmd $SUDO apk add --no-cache git
else
  echo "[ERROR] No supported package manager (apt, dnf, pacman, zypper, apk) detected." >&2
  echo "        Install Git manually from https://git-scm.com/download/linux" >&2
  exit 2
fi

if [ "$DRY_RUN" -eq 0 ]; then
  git --version
fi

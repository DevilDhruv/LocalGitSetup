#!/usr/bin/env bash
# Detect Linux distribution, architecture, sudo, and package managers (Bash 3.2+ safe)
set -euo pipefail

DISTRO_ID="unknown"
DISTRO_NAME="Linux"
if [ -r /etc/os-release ]; then
  # Parse safely without sourcing untrusted shell code
  DISTRO_ID="$(grep -E '^ID=' /etc/os-release | head -n 1 | cut -d= -f2- | tr -d '"' | tr '[:upper:]' '[:lower:]')"
  DISTRO_NAME="$(grep -E '^PRETTY_NAME=' /etc/os-release | head -n 1 | cut -d= -f2- | tr -d '"')"
fi

ARCH="$(uname -m)"
HAS_SUDO="no"
command -v sudo >/dev/null 2>&1 && HAS_SUDO="yes"

PKGS=""
for pm in apt dnf pacman zypper apk; do
  if command -v "$pm" >/dev/null 2>&1; then
    PKGS="${PKGS:+$PKGS,}$pm"
  fi
done

printf 'OS=linux\nDISTRO_ID=%s\nDISTRO_NAME=%s\nARCH=%s\nHAS_SUDO=%s\nPACKAGE_MANAGERS=%s\n' \
  "$DISTRO_ID" "$DISTRO_NAME" "$ARCH" "$HAS_SUDO" "${PKGS:-none}"

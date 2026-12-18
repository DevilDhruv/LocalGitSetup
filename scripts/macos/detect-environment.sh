#!/usr/bin/env bash
# Detect macOS version, architecture (Intel / Apple Silicon), Homebrew, and Xcode CLT
set -euo pipefail

ARCH="$(uname -m)"
MAC_VER="$(sw_vers -productVersion 2>/dev/null || echo 'unknown')"
PKGS=""
if command -v brew >/dev/null 2>&1; then
  PKGS="brew"
fi
if xcode-select -p >/dev/null 2>&1; then
  PKGS="${PKGS:+$PKGS,}xcode"
fi

printf 'OS=macos\nDISTRO_ID=macos\nDISTRO_NAME=macOS %s\nARCH=%s\nHAS_SUDO=yes\nPACKAGE_MANAGERS=%s\n' \
  "$MAC_VER" "$ARCH" "${PKGS:-none}"

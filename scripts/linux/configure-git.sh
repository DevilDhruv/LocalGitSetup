#!/usr/bin/env bash
# Apply validated Git identity and safe Linux line-ending defaults
set -euo pipefail
SCOPE="${1:---global}"
USER_NAME="${2:-}"
USER_EMAIL="${3:-}"
DEFAULT_BRANCH="${4:-main}"
EDITOR_CMD="${5:-}"
DRY_RUN="${6:-0}"

apply_cfg() {
  local key="$1"
  local val="$2"
  [ -z "$val" ] && return 0
  if [ "$DRY_RUN" -eq 1 ]; then
    echo "[DRY-RUN] git config $SCOPE $key \"$val\""
  else
    git config "$SCOPE" "$key" "$val"
  fi
}

apply_cfg "user.name" "$USER_NAME"
apply_cfg "user.email" "$USER_EMAIL"
apply_cfg "init.defaultBranch" "$DEFAULT_BRANCH"
apply_cfg "core.editor" "$EDITOR_CMD"
apply_cfg "core.autocrlf" "input"

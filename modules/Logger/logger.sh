#!/usr/bin/env bash
# LocalGitSetup - Local Session Logger with Automatic Secret Redaction (Bash 3.2+ compatible)

LGS_SESSION_ID=""
LGS_SESSION_DIR=""
LGS_ACTIONS_TMP=""

lgs_redact_text() {
  # Redact GitHub tokens (ghp_, gho_, ghu_, ghs_, ghr_, github_pat_), URL user:pass@, Bearer tokens, and private key markers
  printf '%s' "$1" | sed -E \
    -e 's/(gh[pousr]_[A-Za-z0-9_]+)/[REDACTED_TOKEN]/g' \
    -e 's/(github_pat_[A-Za-z0-9_]+)/[REDACTED_TOKEN]/g' \
    -e 's/(https?:\/\/)[^\/@[:space:]]+:[^\/@[:space:]]+@/\1[REDACTED]@/g' \
    -e 's/(Authorization:[[:space:]]*Bearer[[:space:]]+)[^[:space:]]+/\1[REDACTED]/gi' \
    -e 's/-----BEGIN [A-Z0-9 ]*PRIVATE KEY-----/[REDACTED_PRIVATE_KEY]/g'
}

lgs_json_escape() {
  printf '%s' "$1" | sed -e 's/\\/\\\\/g' -e 's/"/\\"/g' -e 's/	/\\t/g' | tr '\n' ' '
}

lgs_init_session() {
  local root_dir="$1"
  LGS_SESSION_ID="session-$(date '+%Y-%m-%d-%H-%M-%S')"
  LGS_SESSION_DIR="$root_dir/logs/$LGS_SESSION_ID"
  mkdir -p "$LGS_SESSION_DIR"
  chmod 700 "$LGS_SESSION_DIR" 2>/dev/null || true
  : > "$LGS_SESSION_DIR/session.log"
  : > "$LGS_SESSION_DIR/errors.log"
  LGS_ACTIONS_TMP="$LGS_SESSION_DIR/.actions.ndjson"
  : > "$LGS_ACTIONS_TMP"
  printf '[]\n' > "$LGS_SESSION_DIR/actions.json"
}

lgs_log() {
  local level="$1"
  shift
  local raw="$*"
  local safe
  safe="$(lgs_redact_text "$raw")"
  local ts
  ts="$(date '+%Y-%m-%d %H:%M:%S')"
  if [ -n "$LGS_SESSION_DIR" ]; then
    printf '[%s] [%s] %s\n' "$ts" "$level" "$safe" >> "$LGS_SESSION_DIR/session.log"
    if [ "$level" = "ERROR" ]; then
      printf '[%s] %s\n' "$ts" "$safe" >> "$LGS_SESSION_DIR/errors.log"
    fi
  fi
}

lgs_log_action() {
  local action="$1"
  local target="$2"
  local status="$3"
  local approved="${4:-false}"
  local details="${5:-}"
  local ts
  ts="$(date '+%Y-%m-%dT%H:%M:%S')"
  local s_target s_details
  s_target="$(lgs_json_escape "$(lgs_redact_text "$target")")"
  s_details="$(lgs_json_escape "$(lgs_redact_text "$details")")"
  lgs_log "INFO" "ACTION=$action TARGET=$target STATUS=$status APPROVED=$approved $details"
  if [ -n "$LGS_ACTIONS_TMP" ]; then
    printf '{"timestamp":"%s","action":"%s","target":"%s","status":"%s","approved":%s,"details":"%s"}\n' \
      "$ts" "$action" "$s_target" "$status" "$approved" "$s_details" >> "$LGS_ACTIONS_TMP"
    # Rebuild valid JSON array
    {
      printf '[\n'
      awk 'NR>1{print ","} {printf "  %s", $0} END{print ""}' "$LGS_ACTIONS_TMP"
      printf ']\n'
    } > "$LGS_SESSION_DIR/actions.json"
  fi
}

lgs_write_summary() {
  local os_label="$1"
  local git_ver="$2"
  local gh_ver="$3"
  if [ -n "$LGS_SESSION_DIR" ]; then
    {
      printf 'LocalGitSetup Session Summary\n'
      printf 'Session ID : %s\n' "$LGS_SESSION_ID"
      printf 'OS         : %s\n' "$os_label"
      printf 'Git        : %s\n' "$git_ver"
      printf 'GitHub CLI : %s\n' "$gh_ver"
      printf 'Log Folder : %s\n' "$LGS_SESSION_DIR"
      printf 'Privacy    : Stored locally only; tokens and private keys are never logged.\n'
    } > "$LGS_SESSION_DIR/summary.txt"
  fi
}

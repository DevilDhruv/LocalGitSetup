#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
. "$ROOT/modules/Logger/logger.sh"

TMP_LOG_ROOT="$(mktemp -d)"
trap 'rm -rf "$TMP_LOG_ROOT"' EXIT

lgs_init_session "$TMP_LOG_ROOT"
lgs_log "INFO" "Testing token ghp_1234567890abcdef and github_pat_XYZ987654"
lgs_log "INFO" "Bad URL https://alice:SuperSecretPass@github.com/alice/repo.git"
lgs_log "INFO" "Header Authorization: Bearer mySecretJwt123"
lgs_log "INFO" "-----BEGIN OPENSSH PRIVATE KEY-----"

log_content="$(cat "$LGS_SESSION_DIR/session.log")"
! printf '%s' "$log_content" | grep -q 'ghp_1234567890abcdef'
! printf '%s' "$log_content" | grep -q 'github_pat_XYZ987654'
! printf '%s' "$log_content" | grep -q 'SuperSecretPass'
! printf '%s' "$log_content" | grep -q 'mySecretJwt123'
! printf '%s' "$log_content" | grep -q 'BEGIN OPENSSH PRIVATE KEY'
printf '%s' "$log_content" | grep -q '\[REDACTED_TOKEN\]'
printf '%s' "$log_content" | grep -q '\[REDACTED_PRIVATE_KEY\]'

lgs_log_action "TestAction" "https://bob:pass123@github.com/bob/r.git" "SUCCESS" "true" "ghp_abc123"
! grep -q 'pass123' "$LGS_SESSION_DIR/actions.json"
! grep -q 'ghp_abc123' "$LGS_SESSION_DIR/actions.json"

echo "[PASS] unit/test_logger_redaction.sh"

#!/usr/bin/env bash
# LocalGitSetup Automated Test Runner (safe, isolated, zero real GitHub mutations)
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

echo "=== LocalGitSetup Automated Test Suite ==="
bash "$ROOT/tests/unit/test_detectors_and_validators.sh"
bash "$ROOT/tests/unit/test_logger_redaction.sh"
bash "$ROOT/tests/unit/test_backup_rollback.sh"
bash "$ROOT/tests/integration/test_repo_and_cli.sh"
echo "ALL LOCALGITSETUP TESTS PASSED."

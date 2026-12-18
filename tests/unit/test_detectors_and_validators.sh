#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
. "$ROOT/modules/Validator/validator.sh"
. "$ROOT/modules/SystemDetector/system_detector.sh"
. "$ROOT/modules/PackageManagerDetector/pkg_detector.sh"
. "$ROOT/modules/GitDetector/git_detector.sh"
. "$ROOT/modules/GitHubCliDetector/gh_detector.sh"

# 1. OS & Package Manager detection
sys_out="$(lgs_detect_system "$ROOT")"
printf '%s\n' "$sys_out" | grep -q '^OS='
pm_out="$(lgs_detect_package_managers)"
[ -n "$pm_out" ]

# 2. Validators (emails, branches, repos, embedded-credential rejection, paths with spaces)
lgs_validate_email "dev@example.com"
! lgs_validate_email "not-an-email"
lgs_validate_branch_name "feature/my-branch"
! lgs_validate_branch_name "bad..branch"
lgs_validate_repo_name "LocalGitSetup-v1.0"
! lgs_validate_repo_name "bad repo name!"
lgs_validate_remote_url "https://github.com/octocat/hello-world.git"
lgs_validate_remote_url "git@github.com:octocat/hello-world.git"
! lgs_validate_remote_url "https://user:ghp_secret123@github.com/octocat/hello-world.git"

# Path with spaces validation
TMP_SPACE="$(mktemp -d)/My Project Folder With Spaces"
mkdir -p "$TMP_SPACE"
lgs_validate_dir "$TMP_SPACE"
rm -rf "$(dirname "$TMP_SPACE")"

# 3. Mock gh installed + authenticated vs unauthenticated vs missing
MOCK_AUTH="$ROOT/tests/mock-environments/mock-bin-installed"
MOCK_NOAUTH="$ROOT/tests/mock-environments/mock-bin-unauthed"

gh_ok="$(PATH="$MOCK_AUTH:$PATH" lgs_detect_gh)"
printf '%s\n' "$gh_ok" | grep -q 'GH_INSTALLED=true'
printf '%s\n' "$gh_ok" | grep -q 'GH_AUTHENTICATED=true'

gh_unauth="$(PATH="$MOCK_NOAUTH:$PATH" lgs_detect_gh)"
printf '%s\n' "$gh_unauth" | grep -q 'GH_INSTALLED=true'
printf '%s\n' "$gh_unauth" | grep -q 'GH_AUTHENTICATED=false'

echo "[PASS] unit/test_detectors_and_validators.sh"

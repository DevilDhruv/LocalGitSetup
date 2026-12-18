#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
. "$ROOT/modules/Logger/logger.sh"
. "$ROOT/modules/UI/ui.sh"
. "$ROOT/modules/BackupManager/backup_manager.sh"

TMP_ENV="$(mktemp -d)"
trap 'rm -rf "$TMP_ENV"' EXIT

export HOME="$TMP_ENV/home"
mkdir -p "$HOME/.ssh"
printf '[user]\n\tname = Original User\n' > "$HOME/.gitconfig"
printf 'Host github.com\n  User git\n' > "$HOME/.ssh/config"
printf 'FAKE_PRIVATE_KEY_DO_NOT_COPY\n' > "$HOME/.ssh/id_ed25519"
printf 'ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIMockKey user@test\n' > "$HOME/.ssh/id_ed25519.pub"

lgs_init_session "$TMP_ENV"
BDIR="$(lgs_create_backup "$TMP_ENV" "unit-test")"

# Verify private SSH key was NEVER copied into backup!
[ ! -e "$BDIR/id_ed25519" ]
! grep -rq 'FAKE_PRIVATE_KEY_DO_NOT_COPY' "$BDIR"
[ -f "$BDIR/global.gitconfig.bak" ]
[ -f "$BDIR/ssh_config.bak" ]

# Mutate .gitconfig, test dry-run restore (must NOT overwrite), then real restore
printf '[user]\n\tname = Modified User\n' > "$HOME/.gitconfig"
lgs_restore_backup "$TMP_ENV" "$BDIR" 1 >/dev/null
grep -q 'Modified User' "$HOME/.gitconfig"

lgs_restore_backup "$TMP_ENV" "$BDIR" 0 >/dev/null
grep -q 'Original User' "$HOME/.gitconfig"

echo "[PASS] unit/test_backup_rollback.sh"

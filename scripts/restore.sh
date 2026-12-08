#!/usr/bin/env bash
#
# restore.sh - Download a backup from Cloudflare R2 and restore it into
# MongoDB. Stretch goal of the project.
#
# Usage:
#   restore.sh                          restore the latest backup
#   restore.sh --list                   list available backups and exit
#   restore.sh mongodb-20260101-000000.tar.gz   restore one specific backup
#
# Same environment variables as scripts/backup.sh. Optional extras:
#   RESTORE_DIR  local working directory (default: /tmp/db-restore)
#   RESTORE_DROP set to 1 to drop each collection before restoring it
#                (default: off, existing documents are kept)

set -euo pipefail

log()  { printf '[%s] %s\n' "$(date -u '+%Y-%m-%dT%H:%M:%SZ')" "$*"; }
fail() { log "ERROR: $*" >&2; exit 1; }

for var in MONGODB_URI R2_BUCKET R2_ENDPOINT AWS_ACCESS_KEY_ID AWS_SECRET_ACCESS_KEY; do
  [ -n "${!var:-}" ] || fail "missing required environment variable: $var"
done

command -v mongorestore >/dev/null 2>&1 || fail "mongorestore not found in PATH"
command -v aws          >/dev/null 2>&1 || fail "aws CLI not found in PATH"

BACKUP_PREFIX="${BACKUP_PREFIX:-mongodb}"
RESTORE_DIR="${RESTORE_DIR:-/tmp/db-restore}"
RESTORE_DROP="${RESTORE_DROP:-0}"

export AWS_EC2_METADATA_DISABLED=true

list_backups() {
  aws s3api list-objects-v2 \
    --bucket "$R2_BUCKET" \
    --prefix "${BACKUP_PREFIX}/" \
    --query 'sort_by(Contents, &LastModified)[].Key' \
    --output text \
    --endpoint-url "$R2_ENDPOINT" | tr '\t' '\n' | grep -v '^None$' || true
}

if [ "${1:-}" = "--list" ]; then
  list_backups
  exit 0
fi

if [ -n "${1:-}" ]; then
  KEY="$1"
  case "$KEY" in
    */*) ;;  # already a full key
    *) KEY="${BACKUP_PREFIX}/${KEY}" ;;
  esac
else
  KEY="$(list_backups | tail -n 1)"
  [ -n "$KEY" ] || fail "no backups found under s3://${R2_BUCKET}/${BACKUP_PREFIX}/"
fi

log "restoring s3://${R2_BUCKET}/${KEY}"

WORK_DIR="${RESTORE_DIR}/$(date -u '+%Y%m%d-%H%M%S')"
trap 'rm -rf "$WORK_DIR"' EXIT
mkdir -p "$WORK_DIR"

log "downloading backup"
aws s3 cp "s3://${R2_BUCKET}/${KEY}" "${WORK_DIR}/backup.tar.gz" \
  --endpoint-url "$R2_ENDPOINT" --only-show-errors

log "unpacking tarball"
tar -xzf "${WORK_DIR}/backup.tar.gz" -C "$WORK_DIR"
[ -d "${WORK_DIR}/dump" ] || fail "tarball does not contain a dump/ directory"

DROP_ARGS=()
if [ "$RESTORE_DROP" = "1" ]; then
  log "RESTORE_DROP=1: collections will be dropped before restore"
  DROP_ARGS+=(--drop)
else
  log "RESTORE_DROP is off: existing documents are kept"
fi

log "running mongorestore"
mongorestore --uri="$MONGODB_URI" --gzip "${DROP_ARGS[@]}" --dir="${WORK_DIR}/dump"

log "restore finished successfully"

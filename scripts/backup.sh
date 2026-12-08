#!/usr/bin/env bash
#
# backup.sh - Dump MongoDB, pack the dump into a tarball and upload it to
# Cloudflare R2. Old backups are pruned after a successful upload.
#
# Required environment variables:
#   MONGODB_URI           mongodb://user:pass@host:27017/appdb?authSource=admin
#   R2_BUCKET             target bucket name
#   R2_ENDPOINT           https://<account-id>.r2.cloudflarestorage.com
#   AWS_ACCESS_KEY_ID     R2 access key ID
#   AWS_SECRET_ACCESS_KEY R2 secret access key
#
# Optional:
#   BACKUP_PREFIX   object key prefix in the bucket (default: mongodb)
#   RETENTION_COUNT how many backups to keep        (default: 14 = 7 days at 12h)
#   BACKUP_DIR      local working directory         (default: /tmp/db-backups)
#   LOCK_FILE       lock to prevent overlapping runs

set -euo pipefail

log()  { printf '[%s] %s\n' "$(date -u '+%Y-%m-%dT%H:%M:%SZ')" "$*"; }
fail() { log "ERROR: $*" >&2; exit 1; }

for var in MONGODB_URI R2_BUCKET R2_ENDPOINT AWS_ACCESS_KEY_ID AWS_SECRET_ACCESS_KEY; do
  [ -n "${!var:-}" ] || fail "missing required environment variable: $var"
done

command -v mongodump >/dev/null 2>&1 || fail "mongodump not found in PATH"
command -v aws       >/dev/null 2>&1 || fail "aws CLI not found in PATH"

BACKUP_PREFIX="${BACKUP_PREFIX:-mongodb}"
RETENTION_COUNT="${RETENTION_COUNT:-14}"
BACKUP_DIR="${BACKUP_DIR:-/tmp/db-backups}"
LOCK_FILE="${LOCK_FILE:-/tmp/db-backup.lock}"
TIMESTAMP="$(date -u '+%Y%m%d-%H%M%S')"
ARCHIVE_NAME="${BACKUP_PREFIX}-${TIMESTAMP}.tar.gz"
WORK_DIR="${BACKUP_DIR}/${TIMESTAMP}"

# aws CLI v2 tries the EC2 metadata service on timeouts; not useful here.
export AWS_EC2_METADATA_DISABLED=true

# Refuse to run two backups at once (cron overlap, double schedule, ...).
exec 9>"$LOCK_FILE"
flock -n 9 || fail "another backup is already running (lock: $LOCK_FILE)"

trap 'rm -rf "$WORK_DIR"' EXIT

log "starting backup ${ARCHIVE_NAME}"
mkdir -p "$WORK_DIR"

log "running mongodump"
mongodump --uri="$MONGODB_URI" --gzip --out="${WORK_DIR}/dump"

log "packing tarball"
tar -czf "${WORK_DIR}/${ARCHIVE_NAME}" -C "$WORK_DIR" dump
SIZE="$(du -h "${WORK_DIR}/${ARCHIVE_NAME}" | cut -f1)"
log "tarball ready: ${ARCHIVE_NAME} (${SIZE})"

log "uploading to r2://${R2_BUCKET}/${BACKUP_PREFIX}/${ARCHIVE_NAME}"
aws s3 cp "${WORK_DIR}/${ARCHIVE_NAME}" \
  "s3://${R2_BUCKET}/${BACKUP_PREFIX}/${ARCHIVE_NAME}" \
  --endpoint-url "$R2_ENDPOINT" \
  --only-show-errors
log "upload complete"

# Retention: keep only the newest RETENTION_COUNT objects under the prefix.
log "applying retention (keep newest ${RETENTION_COUNT})"
mapfile -t KEYS < <(
  aws s3api list-objects-v2 \
    --bucket "$R2_BUCKET" \
    --prefix "${BACKUP_PREFIX}/" \
    --query 'sort_by(Contents, &LastModified)[].Key' \
    --output text \
    --endpoint-url "$R2_ENDPOINT" | tr '\t' '\n' | grep -v '^None$' || true
)
TOTAL="${#KEYS[@]}"
DELETE_COUNT=$(( TOTAL - RETENTION_COUNT ))
if [ "$DELETE_COUNT" -gt 0 ]; then
  for (( i = 0; i < DELETE_COUNT; i++ )); do
    log "deleting old backup ${KEYS[$i]}"
    aws s3 rm "s3://${R2_BUCKET}/${KEYS[$i]}" \
      --endpoint-url "$R2_ENDPOINT" --only-show-errors
  done
else
  log "nothing to delete (${TOTAL} objects, keep ${RETENTION_COUNT})"
fi

log "backup finished successfully"

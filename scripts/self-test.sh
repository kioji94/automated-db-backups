#!/usr/bin/env bash
#
# self-test.sh - secret-free end-to-end test of backup.sh + restore.sh.
#
# Runs the real scripts against a throwaway MongoDB and a fake S3 endpoint
# (moto in CI, or anything S3-compatible locally): seed data, back up, check
# the object landed, wipe the database, restore, and verify the row counts.
#
# Required environment (same names as backup.sh; dummy values are fine):
#   MONGODB_URI   without a database in the path, e.g. mongodb://127.0.0.1:27017
#   R2_BUCKET     any bucket name, it is created if missing
#   R2_ENDPOINT   e.g. http://127.0.0.1:5000
#   AWS_ACCESS_KEY_ID / AWS_SECRET_ACCESS_KEY   dummies accepted by moto
#
# Optional: BACKUP_PREFIX (default ci-test), EXPECT_USERS (50), EXPECT_PRODUCTS (20)

set -euo pipefail

log()  { printf '[%s] %s\n' "$(date -u '+%Y-%m-%dT%H:%M:%SZ')" "$*"; }
fail() { log "ERROR: $*" >&2; exit 1; }

for var in MONGODB_URI R2_BUCKET R2_ENDPOINT AWS_ACCESS_KEY_ID AWS_SECRET_ACCESS_KEY; do
  [ -n "${!var:-}" ] || fail "missing required environment variable: $var"
done
command -v mongosh >/dev/null 2>&1 || fail "mongosh not found in PATH"
command -v aws     >/dev/null 2>&1 || fail "aws CLI not found in PATH"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export BACKUP_PREFIX="${BACKUP_PREFIX:-ci-test}"
EXPECT_USERS="${EXPECT_USERS:-50}"
EXPECT_PRODUCTS="${EXPECT_PRODUCTS:-20}"
export AWS_EC2_METADATA_DISABLED=true

# moto and MinIO need path-style addressing; R2 itself is not used here.
if [ -z "${AWS_CONFIG_FILE:-}" ]; then
  AWS_CONFIG_FILE="$(mktemp)"
  export AWS_CONFIG_FILE
  {
    printf '[default]\n'
    printf 'region = auto\n'
    printf 's3 =\n  addressing_style = path\n'
  } > "$AWS_CONFIG_FILE"
fi

log "waiting for MongoDB at $MONGODB_URI"
READY=0
for _ in $(seq 1 30); do
  if mongosh --quiet "$MONGODB_URI" --eval 'db.runCommand({ ping: 1 })' >/dev/null 2>&1; then
    READY=1
    break
  fi
  sleep 1
done
[ "$READY" = "1" ] || fail "MongoDB not reachable at $MONGODB_URI"

log "creating bucket $R2_BUCKET if missing"
aws s3 mb "s3://$R2_BUCKET" --endpoint-url "$R2_ENDPOINT" 2>/dev/null || true

APP_URI="${MONGODB_URI}/appdb"

log "wiping any previous test data"
mongosh --quiet "$APP_URI" --eval 'db.users.drop(); db.products.drop()'

log "seeding sample data"
mongosh --quiet "$APP_URI" "$SCRIPT_DIR/seed.js"

log "running backup.sh"
bash "$SCRIPT_DIR/backup.sh"

COUNT="$(aws s3api list-objects-v2 \
  --bucket "$R2_BUCKET" \
  --prefix "${BACKUP_PREFIX}/" \
  --query 'length(Contents)' \
  --output text \
  --endpoint-url "$R2_ENDPOINT")"
if [ "$COUNT" = "None" ] || [ "$COUNT" -lt 1 ]; then
  fail "no backup objects under s3://$R2_BUCKET/$BACKUP_PREFIX/"
fi
log "backup objects found: $COUNT"

log "wiping the database"
mongosh --quiet "$APP_URI" --eval 'db.users.drop(); db.products.drop()'

log "running restore.sh"
bash "$SCRIPT_DIR/restore.sh"

USERS="$(mongosh --quiet "$APP_URI" --eval 'db.users.countDocuments({})')"
PRODUCTS="$(mongosh --quiet "$APP_URI" --eval 'db.products.countDocuments({})')"
log "after restore: users=$USERS products=$PRODUCTS"

if [ "$USERS" != "$EXPECT_USERS" ] || [ "$PRODUCTS" != "$EXPECT_PRODUCTS" ]; then
  fail "unexpected counts (want $EXPECT_USERS users / $EXPECT_PRODUCTS products)"
fi

log "SELF-TEST PASSED"

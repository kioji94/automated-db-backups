# 09 - Stretch goal: restore

`scripts/restore.sh` downloads a backup from R2 and runs `mongorestore`.

## List what is available

```bash
set -a; . /etc/db-backups/backup.env; set +a
/opt/db-backups/scripts/restore.sh --list
```

## Restore the latest backup

```bash
/opt/db-backups/scripts/restore.sh
```

## Restore a specific backup

```bash
/opt/db-backups/scripts/restore.sh mongodb-20261207-001703.tar.gz
```

## Overwrite vs merge

By default the restore merges: existing documents are kept and restored
documents with the same `_id` are skipped. To make the database match the
backup exactly, drop each collection as it is restored:

```bash
RESTORE_DROP=1 /opt/db-backups/scripts/restore.sh
```

## A real disaster drill (do this once)

1. Note the row count: `mongosh "$MONGODB_URI" --eval 'db.users.countDocuments({})'`
2. Drop the data: `mongosh "$MONGODB_URI" --eval 'db.users.drop(); db.products.drop()'`
3. Restore: `RESTORE_DROP=1 scripts/restore.sh`
4. Count again. The numbers should match step 1.

Practising the restore is the whole point of the stretch goal: a backup you
have never restored is a hypothesis, not a backup.

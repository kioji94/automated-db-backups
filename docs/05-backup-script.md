# 05 - The backup script

`scripts/backup.sh` does, in order:

1. checks the required environment variables and tools,
2. takes an `flock` so two runs cannot overlap,
3. runs `mongodump --gzip` into a temp directory,
4. packs the dump into a `mongodb-YYYYMMDD-HHMMSS.tar.gz` tarball,
5. uploads it to `s3://$R2_BUCKET/$BACKUP_PREFIX/` with the aws CLI,
6. deletes older backups so only the newest `RETENTION_COUNT` stay.

## Configure

```bash
sudo mkdir -p /etc/db-backups
sudo cp .env.example /etc/db-backups/backup.env
sudo chmod 600 /etc/db-backups/backup.env
sudo editor /etc/db-backups/backup.env
```

## First manual run

```bash
set -a; . /etc/db-backups/backup.env; set +a
/opt/db-backups/scripts/backup.sh
```

Expected tail:

```
[...] upload complete
[...] nothing to delete (1 objects, keep 14)
[...] backup finished successfully
```

Verify in the R2 dashboard (or `aws s3 ls s3://$R2_BUCKET/mongodb/
--endpoint-url $R2_ENDPOINT`) that the tarball is there.

Do not continue to a schedule until this manual run works.

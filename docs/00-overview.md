# 00 - Overview

## Goal

Back up a MongoDB database every 12 hours and upload the backup to
Cloudflare R2 (S3-compatible object storage with a free tier), then be able
to restore from any of those backups.

## Architecture

```
 +-------------------+        +-----------------------+        +-------------------+
 |  Ubuntu server    |        |  scheduler (one of)   |        |  Cloudflare R2    |
 |                   |        |  - cron on the server |        |  bucket           |
 |  mongod  <--------|--------|  - GitHub Actions     |        |                   |
 |  (appdb)          | dump   |  - GitLab CI schedule |        |  mongodb/         |
 |                   |        |          |            |        |   - 2026..tar.gz  |
 +-------------------+        |          v            |        |   - ...           |
          ^                   |  scripts/backup.sh    | -----> |  (keeps last 14)  |
          |                   +-----------------------+        +-------------------+
          |                                                           |
          +----------------------  scripts/restore.sh  <--------------+
```

`backup.sh` runs `mongodump --gzip`, packs the dump into a tarball, uploads
it with the aws CLI (R2 speaks the S3 API), and prunes old backups so only
the newest `RETENTION_COUNT` (default 14 = 7 days) are kept.

## Steps

| # | Step | Doc |
|---|------|-----|
| 1 | A server (DigitalOcean, or anything with Ubuntu) | [01-server-setup.md](01-server-setup.md) |
| 2 | MongoDB installed and running on it | [02-mongodb-setup.md](02-mongodb-setup.md) |
| 3 | Seed data, so there is something to back up | [03-seed-data.md](03-seed-data.md) |
| 4 | Cloudflare R2 bucket + API token | [04-cloudflare-r2-setup.md](04-cloudflare-r2-setup.md) |
| 5 | The backup script and a first manual run | [05-backup-script.md](05-backup-script.md) |
| 6 | Schedule option A: cron on the server | [06-schedule-cron.md](06-schedule-cron.md) |
| 7 | Schedule option B: GitHub Actions | [07-schedule-github-actions.md](07-schedule-github-actions.md) |
| 8 | Schedule option C: GitLab CI schedule | [08-schedule-gitlab-ci.md](08-schedule-gitlab-ci.md) |
| 9 | Stretch goal: restore from a backup | [09-restore.md](09-restore.md) |
| 10 | Troubleshooting and costs | [10-troubleshooting.md](10-troubleshooting.md) |

Pick exactly ONE of steps 6, 7, 8. Running two schedules doubles the
backups (harmless, but pointless).

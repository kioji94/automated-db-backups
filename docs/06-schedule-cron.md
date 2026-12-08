# 06 - Schedule option A: cron on the server

This is the recommended option: the dump never leaves the server unencrypted
except on its way to R2 over TLS, and mongod can stay bound to localhost.

## Install

```bash
sudo cp cron/mongodb-backup.cron /etc/cron.d/mongodb-backup
sudo chmod 644 /etc/cron.d/mongodb-backup
```

The entry runs at 00:17 and 12:17 UTC every day, loads
`/etc/db-backups/backup.env`, runs the backup and appends to
`/var/log/mongodb-backup.log`.

Check it ran:

```bash
tail -f /var/log/mongodb-backup.log
grep CRON /var/log/syslog | tail
```

## Timezone note

Cron uses the server's local time (usually UTC on a fresh VPS). The offset
`:17` avoids the top-of-the-hour rush. Change the line to taste; verify with
`crontab`-style syntax checkers such as crontab.guru.

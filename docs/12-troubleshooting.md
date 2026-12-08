# 10 - Troubleshooting and costs

## Common errors

**`missing required environment variable: ...`**
You did not load the env file: `set -a; . /etc/db-backups/backup.env; set +a`.

**`another backup is already running`**
A previous run is still going, or it died and left the lock. Check
`ps aux | grep backup.sh`; remove `$LOCK_FILE` only if no run is active.

**mongodump: `Authentication failed`**
Wrong user/password in `MONGODB_URI`, wrong `authSource`, or auth enabled
without the user created (see [02](02-mongodb-setup.md)).

**mongodump: connection refused / timed out**
From the server itself: is `mongod` up (`systemctl status mongod`)? From a
CI runner: is 27017 open in the firewall and is mongod bound to a public
interface with TLS + auth? See [07](07-schedule-github-actions.md).

**aws: `An error occurred (SignatureDoesNotMatch)`**
Wrong R2 secret key, or the endpoint does not match the account. The
endpoint must be `https://<ACCOUNT_ID>.r2.cloudflarestorage.com`.

**aws: `AccessDenied` on upload**
The R2 token is read-only or scoped to a different bucket. Recreate it with
Object Read & Write on the right bucket (see [04](04-cloudflare-r2-setup.md)).

**Nothing at 00:17 / 12:17 (cron)**
Check `/var/log/mongodb-backup.log` and `grep CRON /var/log/syslog`. The
cron file must end with a newline and be mode 644.

## Costs

- **R2**: free tier covers this project easily (14 tarballs of a seed
  database are a few MB). Class A/B operations on this scale are also within
  the free allowance as of writing; check current terms.
- **Server**: the one real cost. A 1 GB droplet/VM bills by the hour.
  `terraform destroy` (or delete the VM) when you finish each session.
- **GitHub Actions / GitLab CI**: the backup job runs under a minute; on
  private repos it counts against the free monthly minutes. The public-repo
  free allowances are effectively unlimited for this.

## Teardown

```bash
cd terraform && terraform destroy       # server
# R2: empty and delete the bucket in the dashboard
```

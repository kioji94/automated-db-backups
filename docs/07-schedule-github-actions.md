# 07 - Schedule option B: GitHub Actions

`.github/workflows/backup.yml` runs the same `scripts/backup.sh` on a
GitHub-hosted runner every 12 hours (`cron: '17 */12 * * *'`), or by hand
via the Actions tab.

## Important: network exposure

With this option `mongodump` runs on GitHub's machines, so MongoDB must be
reachable from the internet. Before enabling this workflow:

1. Enable authentication (see [02](02-mongodb-setup.md)) - mandatory.
2. Enable TLS in `/etc/mongod.conf` (self-signed is enough for a practice;
   add `&tls=true&tlsAllowInvalidCertificates=true` to the URI, or properly
   provision a certificate).
3. Open 27017 in your firewall. GitHub runner IPs are huge ranges
   (`gh api meta` -> `actions`), so practical allowlisting is poor; treat
   the port as public and rely on auth + TLS.

If that makes you uncomfortable, use the cron option ([06](06-schedule-cron.md))
instead. It is the better default.

## Set the secrets

Repo -> Settings -> Secrets and variables -> Actions -> New repository
secret, one per name:

| Secret | Value |
|--------|-------|
| `MONGODB_URI` | `mongodb://backupuser:...@SERVER_IP:27017/appdb?authSource=admin&tls=true&tlsAllowInvalidCertificates=true` |
| `R2_BUCKET` | your bucket |
| `R2_ENDPOINT` | `https://<ACCOUNT_ID>.r2.cloudflarestorage.com` |
| `R2_ACCESS_KEY_ID` | from [04](04-cloudflare-r2-setup.md) |
| `R2_SECRET_ACCESS_KEY` | from [04](04-cloudflare-r2-setup.md) |

## Run

Push the repo to GitHub, then Actions -> backup -> Run workflow to test it
immediately instead of waiting for the schedule.

Note: GitHub disables scheduled workflows after 60 days of repo inactivity;
a commit resets that.

# Automated DB Backups

Practice project: back up a MongoDB database every 12 hours and upload the
backups to **Cloudflare R2** (S3-compatible, free tier). Stretch goal: a
one-command restore.

```
mongod --> mongodump --gzip --> .tar.gz --> aws s3 cp --> Cloudflare R2
                                                       \-> prune old backups
```

One `backup.sh`, three ways to schedule it:

| Scheduler | Where it runs | Doc |
|-----------|---------------|-----|
| **cron (recommended)** | on the server itself, mongod stays private | [docs/06](docs/06-schedule-cron.md) |
| GitHub Actions | GitHub runner, needs MongoDB reachable from the internet | [docs/07](docs/07-schedule-github-actions.md) |
| GitLab CI schedule | GitLab runner, same caveat | [docs/08](docs/08-schedule-gitlab-ci.md) |

## Repository layout

```
automated-db-backups/
├── README.md
├── docs/                      step-by-step guides, 00 to 10
├── scripts/
│   ├── backup.sh              dump -> tarball -> R2 -> retention prune
│   ├── restore.sh             stretch goal: download + mongorestore
│   ├── seed.js                sample data (mongosh)
│   └── server-setup.sh        install MongoDB 7.0 + aws CLI on Ubuntu
├── cron/mongodb-backup.cron   /etc/cron.d entry, every 12h
├── terraform/                 optional: DigitalOcean droplet + firewall
├── .github/workflows/
│   ├── backup.yml             scheduled backup from GitHub Actions
│   └── validate.yml           shellcheck + yamllint on every push
├── .gitlab-ci.yml             lint on push, backup on pipeline schedules
├── .env.example               every variable the scripts need
└── .yamllint.yml
```

## Quick start

0. Optional but recommended first step: push the repo and let the
   **self-test** pipeline prove the whole backup/restore cycle works, with
   no secrets at all (see [docs/11](docs/11-ci-self-test.md)).
1. Read [docs/00-overview.md](docs/00-overview.md), then follow the steps in
   order: server -> MongoDB -> seed data -> R2 bucket -> first manual backup.
2. Pick ONE scheduler (cron, GitHub Actions, or GitLab CI).
3. Do the restore drill in [docs/09-restore.md](docs/09-restore.md) at least
   once. A backup you never restored is a hypothesis, not a backup.

## Push to both GitHub and GitLab

Create the empty project on both hosts, then add a single push-remote that
targets both, so one `git push` updates GitHub and GitLab together:

```bash
git init
git add .
git commit -m "Automated MongoDB backups to Cloudflare R2"

# one origin whose PUSH targets are both hosts
git remote add origin git@github.com:YOUR_USER/automated-db-backups.git
git remote set-url --add --push origin git@github.com:YOUR_USER/automated-db-backups.git
git remote set-url --add --push origin git@gitlab.com:YOUR_USER/automated-db-backups.git

git push -u origin main   # pushes to both at once
```

Replace `YOUR_USER` with your GitHub/GitLab username (adjust the path if the
project lives in a group).

## Secrets

Nothing secret is committed. `.env.example` lists every variable; the real
file lives at `/etc/db-backups/backup.env` on the server, or in the CI
secret stores (see docs 07/08).

## Cost warning

The server is the only part that costs money (billed by the hour). R2's
free tier covers this project. Run `terraform destroy` when you finish a
session. See [docs/10](docs/10-troubleshooting.md).

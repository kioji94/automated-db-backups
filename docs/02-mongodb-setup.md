# 02 - MongoDB on the server

If you used the Terraform path, this is already done: cloud-init ran
`scripts/server-setup.sh` on first boot. Check with
`systemctl status mongod` and skip to "Create a user" below.

## By hand (Ubuntu 22.04/24.04)

Copy the repo to the server and run the setup script as root:

```bash
git clone https://github.com/kioji94/automated-db-backups.git /opt/db-backups   # or scp the folder up
cd /opt/db-backups
sudo bash scripts/server-setup.sh
```

The script adds the official MongoDB apt repository, installs
`mongodb-org` 7.0 and `mongodb-database-tools` (mongodump, mongorestore),
installs the aws CLI v2, and starts `mongod` bound to localhost.

## Create a user for the backups

Out of the box mongod has no users and no auth. Create an app database and
a user that can read it (and restore into it):

```bash
mongosh admin
```

```js
db.createUser({
  user: "backupuser",
  pwd: "PICK_A_STRONG_PASSWORD",
  roles: [
    { role: "readWrite", db: "appdb" },
  ],
})
```

Then enable authentication in `/etc/mongod.conf`:

```yaml
security:
  authorization: enabled
```

and restart: `sudo systemctl restart mongod`.

Your `MONGODB_URI` becomes:

```
mongodb://backupuser:PICK_A_STRONG_PASSWORD@127.0.0.1:27017/appdb?authSource=admin
```

Keep mongod on `bindIp: 127.0.0.1` (the default) unless you picked a CI
schedule; see [07-github-actions.md](07-schedule-github-actions.md) for the
tradeoffs.

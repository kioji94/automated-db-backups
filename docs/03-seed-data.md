# 03 - Seed data

A backup of an empty database proves nothing, so insert some sample data:

```bash
mongosh "mongodb://backupuser:PASSWORD@127.0.0.1:27017/appdb?authSource=admin" \
  /opt/db-backups/scripts/seed.js
```

Expected output:

```
users:    50
products: 20
```

Run it again any time to add another batch (ids are random).

Sanity check:

```bash
mongosh ".../appdb?authSource=admin" --eval 'db.users.countDocuments({})'
```

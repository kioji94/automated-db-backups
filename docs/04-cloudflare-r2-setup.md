# 04 - Cloudflare R2

R2 is S3-compatible object storage. The free tier (10 GB stored, generous
request allowances as of writing; check current terms) is more than enough
for this project.

## 1. Create a bucket

Cloudflare dashboard -> R2 Object Storage -> Create bucket, e.g.
`my-mongodb-backups`. Pick a location hint near your server.

## 2. Create an API token

R2 -> Manage R2 API Tokens -> Create API token:

- Permissions: **Object Read & Write**
- Specify bucket(s): select only your backup bucket
- TTL: your choice

Save the **Access Key ID** and **Secret Access Key**.

## 3. Your endpoint

The S3 endpoint is:

```
https://<ACCOUNT_ID>.r2.cloudflarestorage.com
```

The account ID is on the R2 overview page, right column.

## 4. Test it from the server

```bash
export AWS_ACCESS_KEY_ID=...
export AWS_SECRET_ACCESS_KEY=...
aws s3 ls s3://my-mongodb-backups --endpoint-url https://<ACCOUNT_ID>.r2.cloudflarestorage.com
```

An empty reply means it works (the bucket is empty). These four values plus
the bucket name and endpoint are exactly what `.env.example` collects.

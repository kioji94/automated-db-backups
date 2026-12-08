# 11 - Secret-free CI self-test

You can prove the whole backup/restore cycle works before you have any real
database, bucket or secrets. Both CI configs include a self-test that runs
on every push (and by hand):

- **GitHub**: `.github/workflows/self-test.yml` (Actions -> self-test)
- **GitLab**: the `self-test` job in `.gitlab-ci.yml`

Both start a throwaway MongoDB 7 container and a fake S3 server (moto)
inside the job, then run the real `scripts/backup.sh` and
`scripts/restore.sh`:

1. seed 50 users + 20 products,
2. run the backup and check the tarball landed in the bucket,
3. wipe the database,
4. restore from the backup,
5. fail the job unless the counts are back to 50 and 20.

No secrets are needed; the AWS credentials in the job are the dummy strings
`test`/`test`, accepted by moto. Nothing here touches your real R2 bucket,
and the 12-hour schedule is unaffected.

## Run it locally

The same test works on your machine if you have Docker:

```bash
docker run -d --name mongo-test -p 27017:27017 mongo:7
pip install 'moto[server]' awscli
moto_server -p 5000 &

export MONGODB_URI=mongodb://127.0.0.1:27017
export R2_BUCKET=self-test-bucket
export R2_ENDPOINT=http://127.0.0.1:5000
export AWS_ACCESS_KEY_ID=test AWS_SECRET_ACCESS_KEY=test
bash scripts/self-test.sh

docker rm -f mongo-test
```

Once the self-test is green, add the real secrets and switch on the actual
schedule ([06](06-schedule-cron.md), [07](07-schedule-github-actions.md) or
[08](08-schedule-gitlab-ci.md)).

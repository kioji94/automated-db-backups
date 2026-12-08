# 08 - Schedule option C: GitLab CI

`.gitlab-ci.yml` has lint jobs that run on every push, and a `backup` job
that runs only on pipeline schedules. The same network-exposure warning as
[07-github-actions.md](07-schedule-github-actions.md) applies: the runner
connects to MongoDB over the internet.

## Set the variables

Project -> Settings -> CI/CD -> Variables, add (masked, protected off unless
your branch is protected):

- `MONGODB_URI`
- `R2_BUCKET`
- `R2_ENDPOINT`
- `R2_ACCESS_KEY_ID`
- `R2_SECRET_ACCESS_KEY`

(The job maps the last two to `AWS_ACCESS_KEY_ID` / `AWS_SECRET_ACCESS_KEY`
for the aws CLI.)

## Create the schedule

Project -> Build -> Pipeline schedules -> New schedule:

- Interval pattern: `17 */12 * * *`
- Cron timezone: UTC
- Target branch: `main`

Save, then use "Play" on the schedule to test it right away.

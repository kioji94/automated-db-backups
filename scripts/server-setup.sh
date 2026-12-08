#!/usr/bin/env bash
#
# server-setup.sh - Prepare a fresh Ubuntu 22.04/24.04 server:
#   * install MongoDB 7.0 (Community) and the database tools (mongodump ...)
#   * install the aws CLI v2 (used to talk to Cloudflare R2)
#   * enable and start mongod bound to localhost only
#
# Run as root on the server:  sudo bash server-setup.sh
#
# MongoDB stays bound to 127.0.0.1 on purpose. Only open it up if you pick
# the GitHub Actions / GitLab CI schedule (docs/07, docs/08), and then use
# authentication + TLS + a firewall, never a wide-open 27017.

set -euo pipefail

if [ "$(id -u)" -ne 0 ]; then
  echo "run as root: sudo bash $0" >&2
  exit 1
fi

export DEBIAN_FRONTEND=noninteractive

echo "==> installing prerequisites"
apt-get update -qq
apt-get install -y -qq curl gnupg ca-certificates unzip tar gzip cron

echo "==> adding the MongoDB 7.0 apt repository"
install -d -m 0755 /etc/apt/keyrings
if [ ! -f /etc/apt/keyrings/mongodb-server-7.0.gpg ]; then
  curl -fsSL https://pgp.mongodb.com/server-7.0.asc \
    | gpg --dearmor -o /etc/apt/keyrings/mongodb-server-7.0.gpg
fi
# shellcheck source=/dev/null
. /etc/os-release
echo "deb [ arch=amd64,arm64 signed-by=/etc/apt/keyrings/mongodb-server-7.0.gpg ] https://repo.mongodb.org/apt/ubuntu ${VERSION_CODENAME}/mongodb-org/7.0 multiverse" \
  > /etc/apt/sources.list.d/mongodb-org-7.0.list

echo "==> installing mongodb-org and the database tools"
apt-get update -qq
apt-get install -y -qq mongodb-org mongodb-database-tools

echo "==> installing aws CLI v2"
if ! command -v aws >/dev/null 2>&1; then
  curl -fsSL "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o /tmp/awscliv2.zip
  unzip -q /tmp/awscliv2.zip -d /tmp
  /tmp/aws/install --update
  rm -rf /tmp/awscliv2.zip /tmp/aws
fi

echo "==> enabling mongod (bound to 127.0.0.1 by default)"
systemctl enable mongod
systemctl restart mongod

echo "==> done"
mongod --version | head -1
mongodump --version
aws --version
echo
echo "Next: create a user and seed data (docs/03-seed-data.md),"
echo "then configure scripts/backup.sh (docs/05-backup-script.md)."

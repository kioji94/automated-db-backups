# 01 - Server

You need one Linux server. Any provider works (DigitalOcean, Hetzner, AWS
EC2, a VPS, even a VM on your own machine). The docs assume Ubuntu 22.04 or
24.04.

## Option A: Terraform (DigitalOcean)

`terraform/` creates a droplet with MongoDB already installed (it runs
`scripts/server-setup.sh` on first boot) and a firewall that only allows
SSH from your IP.

```bash
cd terraform
cp terraform.tfvars.example terraform.tfvars   # fill in ssh_key_id, allowed_ip
export TF_VAR_do_token="dop_v1_..."            # DigitalOcean API token
terraform init
terraform apply
terraform output droplet_ip
```

Find your SSH key fingerprint: DigitalOcean dashboard -> Settings ->
Security -> SSH keys. Your own IP: `curl -4 ifconfig.me`, then write it as
`x.x.x.x/32` in `terraform.tfvars`.

A `s-1vcpu-1gb` droplet is enough for this practice. It bills by the hour,
so run `terraform destroy` when you are done.

## Option B: By hand

1. Create an Ubuntu 24.04 droplet/VM on any provider.
2. Add your SSH key, log in: `ssh root@SERVER_IP`.
3. Continue to [02-mongodb-setup.md](02-mongodb-setup.md).

## Firewall note

The Terraform setup opens only port 22, only to your IP. MongoDB is NOT
exposed to the internet. That is the right default; only revisit it if you
pick the GitHub Actions or GitLab CI schedule ([07](07-schedule-github-actions.md)).

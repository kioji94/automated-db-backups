terraform {
  required_version = ">= 1.5"

  required_providers {
    digitalocean = {
      source  = "digitalocean/digitalocean"
      version = "~> 2.40"
    }
  }
}

provider "digitalocean" {
  token = var.do_token
}

resource "digitalocean_droplet" "mongodb" {
  name   = "mongodb-backups-demo"
  region = var.region
  size   = var.size
  image  = "ubuntu-24-04-x64"

  ssh_keys = [var.ssh_key_id]

  # Installs MongoDB 7.0, the database tools and the aws CLI on first boot.
  # The script is a plain bash script, which cloud-init runs as userdata.
  user_data = file("${path.module}/../scripts/server-setup.sh")

  tags = ["mongodb", "backups", "practice"]
}

# Only SSH from your own IP. MongoDB (27017) is never exposed: mongod binds
# to localhost and no firewall rule opens it. If you later pick the GitHub
# Actions or GitLab CI schedule, read docs/07-github-actions.md about the
# network exposure tradeoffs before opening 27017.
resource "digitalocean_firewall" "mongodb" {
  name        = "mongodb-backups-demo"
  droplet_ids = [digitalocean_droplet.mongodb.id]

  inbound_rule {
    protocol         = "tcp"
    port_range       = "22"
    source_addresses = [var.allowed_ip]
  }

  outbound_rule {
    protocol              = "tcp"
    port_range            = "1-65535"
    destination_addresses = ["0.0.0.0/0", "::/0"]
  }

  outbound_rule {
    protocol              = "udp"
    port_range            = "1-65535"
    destination_addresses = ["0.0.0.0/0", "::/0"]
  }

  outbound_rule {
    protocol              = "icmp"
    destination_addresses = ["0.0.0.0/0", "::/0"]
  }
}

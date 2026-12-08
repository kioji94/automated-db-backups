output "droplet_ip" {
  description = "Public IPv4 address of the MongoDB server."
  value       = digitalocean_droplet.mongodb.ipv4_address
}

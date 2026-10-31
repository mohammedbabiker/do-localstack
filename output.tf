output "droplet_ip" {
  description = "Public IP address of the newly created Droplet"
  value       = digitalocean_droplet.localstack.ipv4_address
}

output "droplet_id" {
  description = "ID of the LocalStack Droplet."
  value       = digitalocean_droplet.localstack.id
}

output "localstack_endpoint" {
  description = "URL to access the LocalStack API (wait a minute for Ansible to finish)"
  value       = "http://${digitalocean_droplet.localstack.ipv4_address}:4566"
}

output "ssh_command" {
  description = "Command that opens a root shell on the Droplet."
  value       = "ssh -i ${local.ssh_private_keys} root@${digitalocean_droplet.localstack.ipv4_address}"
}

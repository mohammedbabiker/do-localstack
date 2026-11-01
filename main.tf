terraform {
  required_version = ">= 1.5.0"

  required_providers {
    digitalocean = {
      source  = "digitalocean/digitalocean"
      version = "~> 2.0"
    }
  }
}

# Configure the DigitalOcean Provider
# provider "digitalocean" {
#   token = var.do_token
# }

locals {
  localstack_port  = 4566
  anywhere         = ["0.0.0.0/0", "::/0"]
  ssh_private_keys = pathexpand(coalesce(var.ssh_private_keys, trimsuffix(var.ssh_private_keys, ".pub")))
}

# 1. Create the SSH Key in DigitalOcean
resource "digitalocean_ssh_key" "macair" {
  name       = "terraform-localstack-key"
  public_key = file("${var.ssh_keys[0]}")
}

resource "digitalocean_tag" "firewall" {
  name = "${var.name}-fw"
}

resource "digitalocean_firewall" "localstack" {
  name = "${var.name}-fw"
  tags = [digitalocean_tag.firewall.id]

  inbound_rule {
    protocol         = "tcp"
    port_range       = "22"
    source_addresses = var.allowed_source_cidrs
  }

  inbound_rule {
    protocol         = "tcp"
    port_range       = tostring(local.localstack_port)
    source_addresses = var.allowed_source_cidrs
  }

  inbound_rule {
    protocol         = "icmp"
    source_addresses = var.allowed_source_cidrs
  }

  # Cloud Firewalls drop anything not explicitly allowed, outbound included.
  # apt, Docker Hub and LocalStack licence activation all need egress.
  outbound_rule {
    protocol              = "tcp"
    port_range            = "1-65535"
    destination_addresses = local.anywhere
  }

  outbound_rule {
    protocol              = "udp"
    port_range            = "1-65535"
    destination_addresses = local.anywhere
  }

  outbound_rule {
    protocol              = "icmp"
    destination_addresses = local.anywhere
  }
}

# Create a new Web Droplet in the nyc2 region
resource "digitalocean_droplet" "localstack" {
  image      = var.image
  name       = var.name
  region     = var.region
  size       = var.size
  tags       = concat(var.tags, [digitalocean_tag.firewall.id])
  ssh_keys   = [digitalocean_ssh_key.macair.id]
  depends_on = [digitalocean_firewall.localstack]
  backups    = false

  # only if backups is true
  # backup_policy {
  #   plan    = "weekly"
  #   weekday = "TUE"
  #   hour    = 8
  # }
  lifecycle {
    # When a change forces replacement, the new Droplet is up before the old one goes.
    create_before_destroy = true

    # Rotating the uploaded key must not silently rebuild a running host.
    # Roll a new key onto a fresh Droplet deliberately with:
    #   terraform apply -replace=digitalocean_droplet.localstack
    ignore_changes = [ssh_keys]
  }
}

variable "do_token" {
  description = "DigitalOcean API Personal Access Token."
  type        = string
  sensitive   = true

  validation {
    condition     = length(trimspace(var.do_token)) > 0
    error_message = "do_token must not be empty."
  }
}
variable "image" {
  description = "The image to use for the Droplet."
  type        = string
  default     = "ubuntu-22-04-x64"
}
variable "name" {
  description = "Droplet hostname. Also prefixes the SSH key, firewall and firewall tag names."
  type        = string
  default     = "localstack-server"

  validation {
    condition     = can(regex("^[a-z0-9]([a-z0-9-]{0,58}[a-z0-9])?$", var.name))
    error_message = "name must be a lowercase hostname label: a-z, 0-9 and hyphens, at most 60 characters, no leading or trailing hyphen."
  }
}
variable "region" {
  description = "DigitalOcean region"
  type        = string
  default     = "MKC1"

}
variable "size" {
  description = "Droplet size slug. LocalStack needs about 4 GB of RAM to run comfortably."
  type        = string
  default     = "s5-2vcpu-4gb-30gb"

}
variable "tags" {
  description = "A list of tags to apply to the Droplet."
  type        = list(string)
  default = [
    "localstack",
    "terraform",
    "dev"
  ]
}
variable "ssh_keys" {
  description = "A list of SSH keys to use for the Droplet."
  type        = list(string)
  default     = ["~/.ssh/digitalocean.pub"]
}

variable "ssh_private_keys" {
  description = "Path to the private key Ansible connects with. Defaults to ssh_key_path without the .pub suffix."
  type        = string
  default     = null
}

variable "allowed_source_cidrs" {
  description = "CIDR blocks allowed to reach SSH (22) and LocalStack (4566), e.g. [\"203.0.113.10/32\"]."
  type        = list(string)

  validation {
    condition     = length(var.allowed_source_cidrs) > 0 && alltrue([for c in var.allowed_source_cidrs : can(cidrhost(c, 0))])
    error_message = "allowed_source_cidrs must be a non-empty list of valid CIDR blocks, e.g. 203.0.113.10/32."
  }

  validation {
    condition     = !anytrue([for c in var.allowed_source_cidrs : contains(["0.0.0.0/0", "::/0"], c)])
    error_message = "Refusing to open SSH and LocalStack to the whole internet: LocalStack has no authentication and its container controls the host's Docker daemon."
  }
}

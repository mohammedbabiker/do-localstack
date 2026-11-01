# Install LocalStack on the Terraform-created DigitalOcean Droplet

Terraform creates the Droplet; Ansible connects to it over SSH and installs
Docker and LocalStack. Run Terraform first, then follow these instructions from
the project root. The playbook currently supports Debian- and Ubuntu-based
Droplets.

## 1. Configure the SSH key in DigitalOcean and Terraform

Create an SSH key pair locally if you do not already have one:

```sh
ssh-keygen -t ed25519 -C "localstack-droplet"
```

Add the **public** key (for example, `~/.ssh/id_ed25519.pub`) to your
DigitalOcean account under **Settings → Security → SSH keys**. Do not upload or
share the private key (`~/.ssh/id_ed25519`).

In `terraform.tfvars`, set `ssh_keys` to the DigitalOcean key ID or
fingerprint for that public key. For example:

```hcl
# get the key fingerpirint:
ssh-keygen -E md5 -lf ~/.ssh/kay.pub | awk '{print $2}'|cut -d ':' -f2-

ssh_keys = ["YOUR_DIGITALOCEAN_SSH_KEY_ID_OR_FINGERPRINT"]
```

The private key must remain on the computer running Ansible. Terraform tells
DigitalOcean which public key to install on the Droplet; Ansible uses the
matching private key to authenticate.

## 2. Create the Droplet and find its IP address

From the project root, initialize Terraform if needed and apply the Droplet
configuration:

```sh
terraform init
```

#### 1* Export TF_VAR_do_token with path *or* just plain text

```sh
export TF_VAR_do_token="$(pass show path/to/file | head -n 1)"
```

#### 2*

```sh
terraform fmt
terraform validate	

terraform plan -out=localstack.tfplan

terraform apply localstack.tfplan
```

In the output, copy the value of `ipv4_address` (not `ipv4_address_private`).

## 3. Set the Ansible host and SSH user

Copy the example inventory and edit it:

```sh
cp terraform.tfvars.example terraform.tfvars
```

Set `ansible_host` to the public IP from the previous step. DigitalOcean Ubuntu
Droplets normally use `root` for SSH; use the login user for your selected image
if it differs. For example:

```sh
export LOCALSTACK_DROPLET_IP="$(terraform output -raw droplet_ip)"
```

### Create encrypted `vault.yaml` 
```bash
ansible-vault create vault.yaml
```

```yaml
---
vault_localstack_auth_token: "<YOUR-LOCALSTACK-AUTH-TOKEN>"
```

## 4. Install the Ansible collection and deploy

From the project root:

```sh
# You can install it inside (venv)
ansible-galaxy collection install -r requirements.yml
ansible localstack -m ansible.builtin.ping \
  --private-key "$HOME/.ssh/id_ed25519"
ansible-playbook playbook.yaml \
  --private-key "$HOME/.ssh/id_ed25519"
```

Replace the private-key path if your key is stored elsewhere. The ping command
checks SSH access before the playbook runs. The playbook uses `become: true` to
perform the required system installation.

To rerun the installation after changing playbook settings, run the
`ansible-playbook` command again. Ansible will apply the changes to the same
Droplet.

## LocalStack access

The playbook binds port `4566` to `127.0.0.1` on the Droplet, so it is not
publicly exposed. To access it from your computer, open an SSH tunnel in a
terminal:

```sh
ssh -i "$HOME/.ssh/id_ed25519" \
  -L 4566:127.0.0.1:4566 root@YOUR_DROPLET_IP
```

Keep the SSH session open, then connect to `http://localhost:4566` on your
computer. Replace `root` if your Droplet uses a different SSH user.

## Optional playbook settings

Pass overrides with `-e`, for example:

```sh
ansible-playbook playbook.yaml \
  --private-key "$HOME/.ssh/id_ed25519" \
  -e localstack_services=s3,sqs
```

| Variable | Default | Purpose |
| --- | --- | --- |
| `localstack_image` | `localstack/localstack:2026` | Container image and tag |
| `localstack_bind_address` | `127.0.0.1` | Droplet interface to bind |
| `localstack_port` | `4566` | Host port |
| `localstack_data_dir` | `/opt/localstack` | Host data directory mounted into the container |
| `localstack_debug` | `false` | Enable LocalStack debug logging |
| `localstack_services` | empty | Optional comma-separated service selection, e.g. `s3,sqs` |

Only change `localstack_bind_address` to a public interface if you also restrict
port `4566` with the Droplet firewall.

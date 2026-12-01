# Let's Encrypt Wildcard Certificate Export

Use Terraform to create an Azure Ubuntu VM, issue a wildcard certificate
through Cloudflare DNS, and download a password-protected PFX.

## Setup

Run from the project directory with Terraform 1.10+, Azure CLI, Bash,
and OpenSSH. Your machine needs SSH access to the VM's public IPv4 address.
Sign in with the same Azure account Terraform uses. It needs permission to
create Azure resources and read the new Storage Account’s access keys.

```bash
az login
az account list -o table
ssh-keygen -t rsa -b 3072 -f ~/.ssh/azure-cert-export
ssh-add ~/.ssh/azure-cert-export
```

Generate the SSH key once. Load it into your running SSH agent before applying.
Create a local `terraform.tfvars` using the example below. Replace the sample
values, including every hostname under `example.com` and the contact email,
with your own before running Terraform:

```hcl
subscription_id     = "<subscription-id>"
ssh_source_cidr     = "<your-public-ipv4>/32"
cloudflare_zone_id  = "<cloudflare-zone-id>"
vm_dns_name         = "vm.certex.example.com"
certificate_domain = "certex.example.com"
certificate_email  = "admin@example.com"
```

- Get the subscription ID from `az account list -o table` and your public IPv4
  from `curl -fsS https://api.ipify.org`.
- Get the zone ID from the Cloudflare zone's Overview page. Pick an unused
  hostname in that zone for `vm_dns_name`.
- Set `certificate_domain` to the base name you want on the certificate
  (without `*.`) and `certificate_email` to your contact address. The certificate
  covers the base name and its wildcard, for example `certex.example.com` and
  `*.certex.example.com`.

Provide a Cloudflare API token with **DNS Edit** for the zone and choose a
password for the PFX. Run this block in your local shell and keep it open
for plan, apply, and cleanup. Terraform marks the Certbot token and PFX password
as ephemeral, so they are omitted from Terraform state and the saved plan.

```bash
printf 'Cloudflare API token: '
read -rs CLOUDFLARE_API_TOKEN
echo
printf 'PFX password: '
IFS= read -rs TF_VAR_pfx_password
echo
export CLOUDFLARE_API_TOKEN TF_VAR_pfx_password
export TF_VAR_certbot_cloudflare_token="$CLOUDFLARE_API_TOKEN"
```

## Run

```bash
terraform init
terraform plan -out=vm.tfplan
terraform apply vm.tfplan
```

Review the plan before applying. Terraform creates a private Blob Storage
container first, then deploys the VM with a static public IP and a DNS-only
A record. It then uses
`remote-exec` to install Certbot and AzCopy, issue the certificate after a
staging check, export it, and upload it to the container. Certbot manages
the temporary TXT records.

Terraform asks Azure CLI for a one-hour, HTTPS-only upload SAS scoped to
the PFX blob. The VM receives this SAS for AzCopy. Terraform's `local-exec`
downloads the PFX using the signed-in Azure CLI account. The local path is printed as `certificate_path`
under `artifacts/`. Keep the PFX and its password somewhere safe.

## Cleanup and retries

Run `terraform destroy` to remove the VM, the A record, the container, and
the uploaded blob. The downloaded PFX remains on your machine.

If the local download fails after the upload, rerun `terraform apply`.
To download again after a successful run, use
`terraform apply -replace=terraform_data.certificate_download`.

variable "subscription_id" {
  description = "Azure subscription ID."
  type        = string
}

variable "location" {
  description = "Azure region."
  type        = string
  default     = "westeurope"
}

variable "prefix" {
  description = "Name suffix for Azure resources. Use a distinct value per deployment."
  type        = string
  default     = "cert-export"

  validation {
    condition     = can(regex("^[a-z0-9]([a-z0-9-]{0,28}[a-z0-9])?$", var.prefix))
    error_message = "Use 1 to 30 lowercase letters, digits, or hyphens, starting and ending with a letter or digit."
  }
}

variable "vm_size" {
  description = "VM SKU available in the selected subscription and region."
  type        = string
  default     = "Standard_B2s"
}

variable "ssh_source_cidr" {
  description = "Public IPv4 address of the SSH client in /32 notation."
  type        = string

  validation {
    condition     = can(cidrnetmask(var.ssh_source_cidr)) && endswith(var.ssh_source_cidr, "/32")
    error_message = "Enter a single IPv4 address in CIDR notation, for example 203.0.113.10/32."
  }
}

variable "ssh_public_key_path" {
  description = "Local path to the RSA public key."
  type        = string
  default     = "~/.ssh/azure-cert-export.pub"
}

variable "cloudflare_zone_id" {
  description = "Cloudflare zone ID for the VM's DNS record."
  type        = string
}

variable "vm_dns_name" {
  description = "Unused hostname in the Cloudflare zone, for example vm.certex.example.com."
  type        = string
}

variable "certificate_domain" {
  description = "Base DNS name included alongside the wildcard."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9]([a-z0-9-]*[a-z0-9])?(\\.[a-z0-9]([a-z0-9-]*[a-z0-9])?)+$", var.certificate_domain))
    error_message = "Enter a lowercase DNS name without a wildcard prefix."
  }
}

variable "certificate_email" {
  description = "Contact email for Let's Encrypt."
  type        = string

  validation {
    condition     = can(regex("^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,}$", var.certificate_email))
    error_message = "Enter a contact email address."
  }
}

variable "certbot_cloudflare_token" {
  description = "Cloudflare DNS Edit token sent to Certbot."
  type        = string
  sensitive   = true
  ephemeral   = true
  nullable    = false

  validation {
    condition     = length(var.certbot_cloudflare_token) > 0 && !can(regex("[\\r\\n]", var.certbot_cloudflare_token))
    error_message = "Enter a nonempty single-line Cloudflare API token."
  }
}

variable "pfx_password" {
  description = "Password for the exported PFX."
  type        = string
  sensitive   = true
  ephemeral   = true
  nullable    = false

  validation {
    condition     = length(var.pfx_password) > 0 && !can(regex("[\\r\\n]", var.pfx_password))
    error_message = "Enter a nonempty single-line PFX password."
  }
}

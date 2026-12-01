resource "cloudflare_dns_record" "vm" {
  zone_id = var.cloudflare_zone_id
  name    = var.vm_dns_name
  type    = "A"
  content = module.ubuntu_vm_key_auth.public_ip
  ttl     = 60
  proxied = false
}

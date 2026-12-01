output "certificate_path" {
  description = "Path to the downloaded, password-protected PFX."
  value       = local.certificate_path
  depends_on  = [terraform_data.certificate_download]
}

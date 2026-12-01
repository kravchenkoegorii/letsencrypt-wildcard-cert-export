locals {
  certificate_file = "${var.certificate_domain}.pfx"
  blob_url         = "${trimsuffix(azurerm_storage_account.certificates.primary_blob_endpoint, "/")}/${azurerm_storage_container.certificates.name}/${local.certificate_file}"
  certificate_path = abspath("${path.root}/artifacts/${local.certificate_file}")
  upload_sas_path  = "${local.certificate_path}.upload-sas"

  storage_cli_environment = {
    AZURE_SUBSCRIPTION = var.subscription_id
    STORAGE_ACCOUNT    = azurerm_storage_account.certificates.name
    STORAGE_CONTAINER  = azurerm_storage_container.certificates.name
    BLOB_NAME          = local.certificate_file
  }

  remote_directory = "/home/${module.ubuntu_vm_key_auth.username}/.certex"
}

resource "terraform_data" "certificate_upload" {
  triggers_replace = [
    module.ubuntu_vm_key_auth.id,
    local.blob_url,
    var.certificate_email,
    filesha256("${path.module}/scripts/vm/install-dependencies.sh"),
    filesha256("${path.module}/scripts/vm/export-certificate.sh"),
    filesha256("${path.module}/scripts/vm/upload-certificate.sh"),
    filesha256("${path.module}/scripts/create-upload-sas.sh"),
  ]

  connection {
    type    = "ssh"
    host    = module.ubuntu_vm_key_auth.public_ip
    user    = module.ubuntu_vm_key_auth.username
    agent   = true
    timeout = "5m"
  }

  provisioner "remote-exec" {
    inline = ["install -d -m 700 '${local.remote_directory}'"]
  }

  provisioner "file" {
    source      = "${path.module}/scripts/vm/"
    destination = local.remote_directory
  }

  provisioner "remote-exec" {
    inline = ["bash '${local.remote_directory}/install-dependencies.sh'"]
  }

  provisioner "local-exec" {
    command     = "bash ./scripts/create-upload-sas.sh"
    working_dir = path.module
    environment = merge(local.storage_cli_environment, { UPLOAD_SAS_PATH = local.upload_sas_path })
  }

  provisioner "file" {
    source      = local.upload_sas_path
    destination = "${local.remote_directory}/upload-sas"
  }

  provisioner "local-exec" {
    command     = "rm -f -- \"$UPLOAD_SAS_PATH\""
    environment = { UPLOAD_SAS_PATH = local.upload_sas_path }
  }

  provisioner "file" {
    content     = "${var.certbot_cloudflare_token}\n${var.pfx_password}\n"
    destination = "${local.remote_directory}/credentials"
  }

  provisioner "remote-exec" {
    inline = [
      "set -e",
      "cd '${local.remote_directory}'",
      "trap 'rm -f credentials upload-sas' EXIT",
      "sudo bash export-certificate.sh '${var.certificate_domain}' '${var.certificate_email}'",
      "bash upload-certificate.sh '${local.certificate_file}' '${local.blob_url}'",
    ]
  }
}

resource "terraform_data" "certificate_download" {
  triggers_replace = [
    terraform_data.certificate_upload.id,
    local.certificate_path,
    filesha256("${path.module}/scripts/download-certificate.sh"),
  ]

  provisioner "local-exec" {
    command     = "bash ./scripts/download-certificate.sh"
    working_dir = path.module
    environment = merge(local.storage_cli_environment, { PFX_PATH = local.certificate_path })
  }
}

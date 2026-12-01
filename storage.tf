resource "azurerm_storage_account" "certificates" {
  name                            = "certex${substr(sha256("${var.subscription_id}/${var.prefix}"), 0, 18)}"
  resource_group_name             = azurerm_resource_group.vm.name
  location                        = azurerm_resource_group.vm.location
  account_tier                    = "Standard"
  account_replication_type        = "LRS"
  allow_nested_items_to_be_public = false
}

resource "azurerm_storage_container" "certificates" {
  name                  = "certificates"
  storage_account_id    = azurerm_storage_account.certificates.id
  container_access_type = "private"
}

resource "azurerm_resource_group" "vm" {
  name     = "rg-${var.prefix}"
  location = var.location
}

resource "azurerm_virtual_network" "vm" {
  name                = "vnet-${var.prefix}"
  location            = azurerm_resource_group.vm.location
  resource_group_name = azurerm_resource_group.vm.name
  address_space       = ["10.42.0.0/16"]
}

resource "azurerm_subnet" "vm" {
  name                            = "snet-${var.prefix}"
  resource_group_name             = azurerm_resource_group.vm.name
  virtual_network_name            = azurerm_virtual_network.vm.name
  address_prefixes                = ["10.42.1.0/24"]
  default_outbound_access_enabled = false
}

module "ubuntu_vm_key_auth" {
  source = "./modules/ubuntu-vm-key-auth"

  resource_group_name               = azurerm_resource_group.vm.name
  resource_group_location           = azurerm_resource_group.vm.location
  subnet_id                         = azurerm_subnet.vm.id
  network_security_group_id         = azurerm_network_security_group.vm.id
  ip_configuration_name             = "ipc-${var.prefix}"
  network_interface_name            = "nic-${var.prefix}"
  os_profile_computer_name          = "vm-${var.prefix}"
  storage_os_disk_name              = "osdisk-${var.prefix}"
  vm_name                           = "vm-${var.prefix}"
  public_ip_name                    = "pip-${var.prefix}"
  os_profile_admin_public_key       = trimspace(file(pathexpand(var.ssh_public_key_path)))
  os_profile_admin_username         = "azureuser"
  vm_size                           = var.vm_size
  storage_os_disk_managed_disk_type = "StandardSSD_LRS"
  tags                              = { Purpose = "certificate-export" }

  depends_on = [azurerm_storage_container.certificates]
}

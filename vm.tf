data "template_file" "cloudinit" {
  template = file("cloud-init.yaml")
}

data "template_cloudinit_config" "config" {
  gzip          = true
  base64_encode = true

  part {
    content_type = "text/cloud-config"
    content      = data.template_file.cloudinit.rendered
  }
}

resource "azurerm_storage_account" "sui" {
  name                     = lower("${var.prefix}sa")
  location                 = var.location
  resource_group_name      = azurerm_resource_group.sui.name
  account_tier             = "Standard"
  account_replication_type = "LRS"
}
resource "azurerm_linux_virtual_machine" "sui" {
  name                = "${var.prefix}-machine"
  resource_group_name = azurerm_resource_group.sui.name
  location            = var.location
  size                = "Standard_E8ads_v5"
  admin_username      = "adminuser"
  network_interface_ids = [
    azurerm_network_interface.sui.id,
  ]

  admin_ssh_key {
    username   = "adminuser"
    public_key = file("~/.ssh/id_ed25519.pub")
  }

  os_disk {
    caching              = "ReadWrite"
    storage_account_type = "Standard_LRS"
  }

  source_image_reference {
    publisher = "Canonical"
    offer     = "0001-com-ubuntu-server-jammy"
    sku       = "22_04-lts-gen2"
    version   = "latest"
  }
  custom_data = data.template_cloudinit_config.config.rendered
  #custom_data = base64encode(file("cloud-init.yaml"))
  boot_diagnostics {
    storage_account_uri = azurerm_storage_account.sui.primary_blob_endpoint
  }
}

resource "azurerm_managed_disk" "sui" {
  name                 = "${var.prefix}-disk"
  location             = var.location
  resource_group_name  = azurerm_resource_group.sui.name
  storage_account_type = "Standard_LRS"
  create_option        = "Empty"
  disk_size_gb         = "1"
}


resource "random_string" "sui" {
  length  = 5
  special = false
  upper   = false
}

resource "azurerm_resource_group" "sui" {
  name     = "${var.prefix}-rg-${random_string.sui.id}"
  location = var.location
}

resource "azurerm_virtual_network" "sui" {
  name                = "${var.prefix}-vnet-${random_string.sui.id}"
  location            = var.location
  resource_group_name = azurerm_resource_group.sui.name
  address_space       = ["192.40.0.0/16"]
}

resource "azurerm_subnet" "sui" {
  for_each             = var.subnets
  name                 = each.key
  resource_group_name  = azurerm_resource_group.sui.name
  virtual_network_name = azurerm_virtual_network.sui.name
  address_prefixes     = each.value
}

resource "azurerm_public_ip" "sui" {
  count               = length(var.pip)
  name                = var.pip[count.index]
  location            = var.location
  resource_group_name = azurerm_resource_group.sui.name
  allocation_method   = "Static"
  sku                 = "Standard"
}

resource "azurerm_bastion_host" "sui" {
  name                = "${var.prefix}-bastionhost-${random_string.sui.id}"
  location            = var.location
  resource_group_name = azurerm_resource_group.sui.name

  ip_configuration {
    name                 = "configuration"
    subnet_id            = azurerm_subnet.sui["AzureBastionSubnet"].id
    public_ip_address_id = azurerm_public_ip.sui[0].id
  }
}

resource "azurerm_network_interface" "sui" {
  name                = "${var.prefix}-nic-${random_string.sui.id}"
  location            = var.location
  resource_group_name = azurerm_resource_group.sui.name

  ip_configuration {
    name                          = "internal"
    subnet_id                     = azurerm_subnet.sui["vm-subnet"].id
    private_ip_address_allocation = "Dynamic"
    public_ip_address_id          = azurerm_public_ip.sui[1].id
  }
}

resource "azurerm_network_security_group" "sui" {
  name                = "${var.prefix}-nsg-${random_string.sui.id}"
  location            = var.location
  resource_group_name = azurerm_resource_group.sui.name
}

resource "azurerm_network_security_rule" "inbound_combined" {
  for_each                    = { for s in var.security_rules : s.name => s }
  name                        = each.value.name
  priority                    = each.value.priority
  direction                   = each.value.direction
  access                      = each.value.access
  protocol                    = each.value.protocol
  source_port_range           = each.value.source_port_range
  destination_port_ranges     = each.value.destination_port_ranges
  source_address_prefix       = each.value.source_address_prefix
  destination_address_prefix  = each.value.destination_address_prefix
  resource_group_name         = azurerm_resource_group.sui.name
  network_security_group_name = azurerm_network_security_group.sui.name
}



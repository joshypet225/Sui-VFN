resource "azurerm_subnet_network_security_group_association" "sui" {
  subnet_id                 = azurerm_subnet.sui["vm-subnet"].id
  network_security_group_id = azurerm_network_security_group.sui.id
}

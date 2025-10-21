output "resource_group_name" {
  description = "Name of the resource group"
  value       = azurerm_resource_group.sui.name
}

output "vnet_name" {
  description = "Name of the virtual network"
  value       = azurerm_virtual_network.sui.name
}

output "subnets" {
  description = "Subnets created in the VNet"
  value       = { for k, s in azurerm_subnet.sui : k => s.id }
}

output "public_ips" {
  description = "Public IP address of the Azure resources"
  value       = { for k, p in azurerm_public_ip.sui : k => p.id }
}

output "vm_private_ip" {
  description = "Private IP address of the VM"
  value       = azurerm_network_interface.sui.ip_configuration[0].private_ip_address
}

output "vm_id" {
  description = "Resource ID of the Linux VM"
  value       = azurerm_linux_virtual_machine.sui.id
}

output "log_analytics_workspace_id" {
  description = "ID of the Log Analytics workspace"
  value       = azurerm_log_analytics_workspace.sui.id
}

output "monitor_action_group_id" {
  description = "ID of the Monitor Action Group for alerts"
  value       = azurerm_monitor_action_group.sui.id
}

output "grafana_url" {
  description = "URL to access Grafana (if exposed)"
  value       = "http://${azurerm_public_ip.sui[0].ip_address}:3000"
}

output "prometheus_url" {
  description = "URL to access Prometheus (if exposed)"
  value       = "http://${azurerm_public_ip.sui[0].ip_address}:9090"
}

output "custom_data_debug" {
  value = filebase64("cloud-init.yaml")
}

resource "azurerm_log_analytics_workspace" "sui" {
  name                = "${var.prefix}-la-${random_string.sui.id}"
  location            = var.location
  resource_group_name = azurerm_resource_group.sui.name
  sku                 = "PerGB2018"
  retention_in_days   = 30
}

data "azurerm_monitor_diagnostic_categories" "vm" {
  resource_id = azurerm_linux_virtual_machine.sui.id
}

resource "azurerm_monitor_diagnostic_setting" "sui" {
  name                       = "${var.prefix}-monitor-${random_string.sui.id}"
  target_resource_id         = data.azurerm_monitor_diagnostic_categories.vm.id
  log_analytics_workspace_id = azurerm_log_analytics_workspace.sui.id

  dynamic "metric" {
    for_each = data.azurerm_monitor_diagnostic_categories.vm.metrics
    content {
      category = metric.value
      enabled  = true
    }
  }

  dynamic "enabled_log" {
    for_each = data.azurerm_monitor_diagnostic_categories.vm.log_category_types
    content {
      category = enabled_log.value
    }
  }
}

resource "azurerm_monitor_action_group" "sui" {
  name                = "CriticalAlertsAction"
  resource_group_name = azurerm_resource_group.sui.name
  short_name          = "sui-alert"

  email_receiver {
    name          = "sendtoadmin"
    email_address = "joshypet225@gmail.com"
  }
}

resource "azurerm_monitor_metric_alert" "sui" {
  name                = "${var.prefix}-metric-${random_string.sui.id}"
  resource_group_name = azurerm_resource_group.sui.name
  scopes              = [azurerm_linux_virtual_machine.sui.id]
  criteria {
    metric_namespace = "Microsoft.Compute/virtualMachines"
    metric_name      = "Percentage CPU"
    aggregation      = "Average"
    operator         = "GreaterThan"
    threshold        = 80
  }
  action {
    action_group_id = azurerm_monitor_action_group.sui.id
  }
}

variable "prefix" {
  type    = string
  default = "Sui"
}

variable "location" {
  type    = string
  default = "eastus2"
}

variable "subnets" {
  type = map(list(any))
  default = {
    vm-subnet          = ["192.40.5.0/24"]
    AzureBastionSubnet = ["192.40.7.0/24"]
  }
}

variable "pip" {
  type    = list(string)
  default = ["AzureBastion", "SuiVM"]
}

variable "client_id" {
  type        = string
  description = "Client ID"
  sensitive   = true
}

variable "client_secret" {
  type        = string
  description = "Client secret"
  sensitive   = true
}

variable "subscription_id" {
  type        = string
  description = "Subscription ID"
  sensitive   = true
}

variable "tenant_id" {
  type        = string
  description = "Tenant ID"
  sensitive   = true
}

variable "security_rules" {
  type = list(object({
    name                       = string
    priority                   = number
    direction                  = string
    access                     = string
    protocol                   = string
    source_port_range          = string
    destination_port_ranges    = list(string)
    source_address_prefix      = string
    destination_address_prefix = string
  }))
  default = [
    {
      name                       = "Allow-Validator"
      priority                   = 100
      direction                  = "Inbound"
      access                     = "Allow"
      protocol                   = "Tcp"
      source_port_range          = "*"
      destination_port_ranges    = ["8080", "8081", "9000", "9184", "9090", "3000"]
      source_address_prefix      = "*"
      destination_address_prefix = "*"
    },
    {
      name                       = "SSH"
      priority                   = 110
      direction                  = "Inbound"
      access                     = "Allow"
      protocol                   = "Tcp"
      source_port_range          = "*"
      destination_port_ranges    = ["22"]
      source_address_prefix      = "102.90.101.245"
      destination_address_prefix = "*"
    },
    {
      name                       = "Consensus-and-Metrics-Pushing"
      priority                   = 130
      direction                  = "Outbound"
      access                     = "Allow"
      protocol                   = "*"
      source_port_range          = "*"
      destination_port_ranges    = ["443", "8081", "8443", "8084"]
      source_address_prefix      = "*"
      destination_address_prefix = "*"
    },
    {
      name                       = "P2P-State-Sync"
      priority                   = 150
      direction                  = "Inbound"
      access                     = "Allow"
      protocol                   = "Udp"
      source_port_range          = "*"
      destination_port_ranges    = ["8084"]
      source_address_prefix      = "*"
      destination_address_prefix = "*"
    }
  ]
}

variable "postgres_password" {
  type        = string
  description = "PostgreSQL Password"
  sensitive   = true
}

variable "grafana_password" {
  type        = string
  description = "Grafana Password"
  sensitive   = true
}

variable "grafana_admin" {
  type        = string
  description = "Grafana ADMIN"
  sensitive   = false
}

variable "email" {
   type = string
   description = "Email"
   sensitive = false
}

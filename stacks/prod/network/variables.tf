variable "subscription_id" {
  description = "Target Azure subscription ID (UUID)."
  type        = string

  validation {
    condition     = can(regex("^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$", var.subscription_id))
    error_message = "subscription_id must be a valid UUID."
  }
}

variable "location" {
  description = "Primary Azure region for hub network resources."
  type        = string
}

variable "network_resource_group_name" {
  description = "Name of the resource group containing hub networking resources."
  type        = string
}

variable "hub_vnet_name" {
  description = "Name of the hub Virtual Network."
  type        = string
}

variable "hub_vnet_address_space" {
  description = "CIDR address spaces for the hub Virtual Network."
  type        = list(string)
}

variable "hub_subnets" {
  description = "Map of hub subnets keyed by a stable logical key."
  type = map(object({
    name             = string
    address_prefixes = list(string)
    nsg_key          = optional(string)
  }))
  default = {}
}

variable "firewall_name" {
  description = "Name of the hub Azure Firewall."
  type        = string
}

variable "firewall_sku_tier" {
  description = "Azure Firewall SKU tier (Standard or Premium)."
  type        = string
  default     = "Standard"

  validation {
    condition     = contains(["Basic", "Standard", "Premium"], var.firewall_sku_tier)
    error_message = "firewall_sku_tier must be 'Basic', 'Standard', or 'Premium'."
  }
}

variable "firewall_public_ip_name" {
  description = "Name of the Standard static Public IP attached to Azure Firewall."
  type        = string
}

variable "firewall_subnet_key" {
  description = "Key in var.hub_subnets identifying AzureFirewallSubnet."
  type        = string
  default     = "firewall"
}

variable "nsgs" {
  description = "Map of Network Security Groups managed via modules/nsg, keyed by stable logical key."
  type = map(object({
    name                = string
    resource_group_name = optional(string)
    location            = optional(string)
    rules = optional(map(object({
      name                                       = string
      priority                                   = number
      direction                                  = string
      access                                     = string
      protocol                                   = string
      description                                = optional(string)
      source_port_range                          = optional(string)
      source_port_ranges                         = optional(set(string))
      destination_port_range                     = optional(string)
      destination_port_ranges                    = optional(set(string))
      source_address_prefix                      = optional(string)
      source_address_prefixes                    = optional(set(string))
      source_application_security_group_ids      = optional(set(string))
      destination_address_prefix                 = optional(string)
      destination_address_prefixes               = optional(set(string))
      destination_application_security_group_ids = optional(set(string))
    })), {})
    tags = optional(map(string), {})
  }))
  default = {}
}

variable "tags" {
  description = "Default tags applied to resources in the network stack."
  type        = map(string)
  default = {
    managed_by = "terraform"
    layer      = "network"
  }
}

variable "name" {
  description = "Name of the Network Security Group."
  type        = string

  validation {
    condition     = can(regex("^[a-zA-Z0-9][a-zA-Z0-9._-]{0,78}[a-zA-Z0-9_]$", var.name))
    error_message = "NSG name must be 2-80 characters, start with alphanumeric, end with alphanumeric or underscore."
  }
}

variable "resource_group_name" {
  description = "Name of the resource group containing the Network Security Group."
  type        = string

  validation {
    condition     = length(trimspace(var.resource_group_name)) > 0
    error_message = "resource_group_name must not be empty."
  }
}

variable "location" {
  description = "Azure region where the Network Security Group exists."
  type        = string

  validation {
    condition     = length(trimspace(var.location)) > 0
    error_message = "location must not be empty."
  }
}

variable "rules" {
  description = "Map of NSG security rules keyed by a stable logical key. Created as standalone azurerm_network_security_rule resources (never inline)."
  type = map(object({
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
  }))
  default = {}

  validation {
    condition = alltrue([
      for k, r in var.rules : r.priority >= 100 && r.priority <= 4096
    ])
    error_message = "Every NSG rule priority must be between 100 and 4096."
  }

  validation {
    condition = alltrue([
      for k, r in var.rules : contains(["Inbound", "Outbound"], r.direction)
    ])
    error_message = "Every NSG rule direction must be 'Inbound' or 'Outbound'."
  }

  validation {
    condition = alltrue([
      for k, r in var.rules : contains(["Allow", "Deny"], r.access)
    ])
    error_message = "Every NSG rule access must be 'Allow' or 'Deny'."
  }

  validation {
    condition = alltrue([
      for k, r in var.rules : contains(["Tcp", "Udp", "Icmp", "Esp", "Ah", "*"], r.protocol)
    ])
    error_message = "Every NSG rule protocol must be one of Tcp, Udp, Icmp, Esp, Ah, or *."
  }
}

variable "tags" {
  description = "Tags to apply to the Network Security Group."
  type        = map(string)
  default     = {}
}

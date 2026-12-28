variable "subscription_id" {
  description = "Target Azure subscription ID (UUID)."
  type        = string

  validation {
    condition     = can(regex("^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$", var.subscription_id))
    error_message = "subscription_id must be a valid UUID."
  }
}

variable "tenant_id" {
  description = "Microsoft Entra tenant ID (UUID) associated with the subscription."
  type        = string

  validation {
    condition     = can(regex("^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$", var.tenant_id))
    error_message = "tenant_id must be a valid UUID."
  }
}

variable "location" {
  description = "Primary Azure region for shared platform resources."
  type        = string
}

variable "shared_resource_group_name" {
  description = "Resource group name holding shared platform singletons (Log Analytics, Key Vault, shared storage)."
  type        = string
}

variable "log_analytics_workspace_name" {
  description = "Name of the central Log Analytics workspace."
  type        = string
}

variable "log_analytics_retention_days" {
  description = "Retention period in days for the central Log Analytics workspace."
  type        = number
  default     = 90
}

variable "key_vault_name" {
  description = "Globally unique name of the platform Key Vault."
  type        = string
}

variable "storage_accounts" {
  description = "Map of shared Storage Accounts keyed by stable logical key."
  type = map(object({
    name                = string
    resource_group_name = optional(string)
    location            = optional(string)
    config = optional(object({
      account_tier                     = optional(string, "Standard")
      account_replication_type         = optional(string, "GRS")
      account_kind                     = optional(string, "StorageV2")
      access_tier                      = optional(string, "Hot")
      min_tls_version                  = optional(string, "TLS1_2")
      https_traffic_only_enabled       = optional(bool, true)
      shared_access_key_enabled        = optional(bool, false)
      allow_nested_items_to_be_public  = optional(bool, false)
      default_to_oauth_authentication  = optional(bool, true)
      cross_tenant_replication_enabled = optional(bool, false)
      public_network_access_enabled    = optional(bool, true)
      blob_properties = optional(object({
        versioning_enabled              = optional(bool, false)
        delete_retention_days           = optional(number)
        container_delete_retention_days = optional(number)
      }))
    }), {})
    containers = optional(map(object({
      name                  = string
      container_access_type = optional(string, "private")
    })), {})
    tags = optional(map(string), {})
  }))
  default = {}
}

variable "tags" {
  description = "Default tags applied to resources in the shared stack."
  type        = map(string)
  default = {
    managed_by = "terraform"
    layer      = "shared"
  }
}

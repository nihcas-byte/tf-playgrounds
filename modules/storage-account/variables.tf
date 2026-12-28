variable "name" {
  description = "Globally unique name of the Storage Account (3-24 lowercase alphanumeric characters)."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9]{3,24}$", var.name))
    error_message = "Storage account name must be 3-24 lowercase letters and digits."
  }
}

variable "resource_group_name" {
  description = "Name of the resource group containing the Storage Account."
  type        = string

  validation {
    condition     = length(trimspace(var.resource_group_name)) > 0
    error_message = "resource_group_name must not be empty."
  }
}

variable "location" {
  description = "Azure region where the Storage Account exists."
  type        = string

  validation {
    condition     = length(trimspace(var.location)) > 0
    error_message = "location must not be empty."
  }
}

variable "config" {
  description = "Storage Account configuration object. Secure defaults are applied for new accounts; for brownfield imports, explicitly set any field whose live Azure value differs so the import plan remains at zero diff."
  type = object({
    account_tier                      = optional(string, "Standard")
    account_replication_type          = optional(string, "GRS")
    account_kind                      = optional(string, "StorageV2")
    access_tier                       = optional(string, "Hot")
    min_tls_version                   = optional(string, "TLS1_2")
    https_traffic_only_enabled        = optional(bool, true)
    shared_access_key_enabled         = optional(bool, false)
    allow_nested_items_to_be_public   = optional(bool, false)
    default_to_oauth_authentication   = optional(bool, true)
    cross_tenant_replication_enabled  = optional(bool, false)
    public_network_access_enabled     = optional(bool, true)
    is_hns_enabled                    = optional(bool, false)
    infrastructure_encryption_enabled = optional(bool, false)
    blob_properties = optional(object({
      versioning_enabled                        = optional(bool, false)
      change_feed_enabled                       = optional(bool, false)
      last_access_time_enabled                  = optional(bool, false)
      delete_retention_days                     = optional(number)
      container_delete_retention_days           = optional(number)
      delete_retention_permanent_delete_allowed = optional(bool, false)
    }))
    network_rules = optional(object({
      default_action             = string
      bypass                     = optional(set(string), ["AzureServices"])
      ip_rules                   = optional(set(string), [])
      virtual_network_subnet_ids = optional(set(string), [])
    }))
  })
  default = {}

  validation {
    condition     = contains(["Standard", "Premium"], var.config.account_tier)
    error_message = "config.account_tier must be 'Standard' or 'Premium'."
  }

  validation {
    condition     = contains(["LRS", "GRS", "RAGRS", "ZRS", "GZRS", "RAGZRS"], var.config.account_replication_type)
    error_message = "config.account_replication_type must be one of LRS, GRS, RAGRS, ZRS, GZRS, RAGZRS."
  }

  validation {
    condition     = contains(["BlobStorage", "BlockBlobStorage", "FileStorage", "Storage", "StorageV2"], var.config.account_kind)
    error_message = "config.account_kind must be a valid Azure Storage kind."
  }

  validation {
    condition     = contains(["TLS1_0", "TLS1_1", "TLS1_2"], var.config.min_tls_version)
    error_message = "config.min_tls_version must be TLS1_0, TLS1_1, or TLS1_2."
  }

  validation {
    condition     = var.config.network_rules == null ? true : contains(["Allow", "Deny"], var.config.network_rules.default_action)
    error_message = "config.network_rules.default_action must be 'Allow' or 'Deny'."
  }

  validation {
    condition     = var.config.blob_properties == null ? true : (var.config.blob_properties.delete_retention_days == null ? true : (var.config.blob_properties.delete_retention_days >= 1 && var.config.blob_properties.delete_retention_days <= 365))
    error_message = "config.blob_properties.delete_retention_days must be between 1 and 365."
  }

  validation {
    condition     = var.config.blob_properties == null ? true : (var.config.blob_properties.container_delete_retention_days == null ? true : (var.config.blob_properties.container_delete_retention_days >= 1 && var.config.blob_properties.container_delete_retention_days <= 365))
    error_message = "config.blob_properties.container_delete_retention_days must be between 1 and 365."
  }
}

variable "containers" {
  description = "Optional map of private blob containers keyed by a stable logical key."
  type = map(object({
    name                  = string
    container_access_type = optional(string, "private")
  }))
  default = {}

  validation {
    condition = alltrue([
      for k, c in var.containers : contains(["blob", "container", "private"], c.container_access_type)
    ])
    error_message = "container_access_type must be 'blob', 'container', or 'private'."
  }
}

variable "tags" {
  description = "Tags to apply to the Storage Account."
  type        = map(string)
  default     = {}
}

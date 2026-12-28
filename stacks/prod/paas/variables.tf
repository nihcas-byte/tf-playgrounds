variable "subscription_id" {
  description = "Target Azure subscription ID (UUID)."
  type        = string

  validation {
    condition     = can(regex("^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$", var.subscription_id))
    error_message = "subscription_id must be a valid UUID."
  }
}

variable "location" {
  description = "Primary Azure region for PaaS resources."
  type        = string
}

variable "paas_resource_group_name" {
  description = "Resource group name holding PaaS workloads (App Service Plans, Linux Web Apps, Storage Accounts)."
  type        = string
}

variable "service_plan_name" {
  description = "Name of the shared Linux App Service Plan singleton."
  type        = string
}

variable "service_plan_sku_name" {
  description = "SKU name for the shared Linux App Service Plan (e.g. P1v3, S1, B1)."
  type        = string
  default     = "P1v3"
}

variable "linux_web_apps" {
  description = "Map of Linux Web Apps managed via modules/linux-web-app, keyed by stable logical key."
  type = map(object({
    name                = string
    resource_group_name = optional(string)
    location            = optional(string)
    service_plan_id     = optional(string)
    config = optional(object({
      https_only                    = optional(bool, true)
      enabled                       = optional(bool, true)
      client_affinity_enabled       = optional(bool, false)
      public_network_access_enabled = optional(bool, true)
      virtual_network_subnet_id     = optional(string)
      identity = optional(object({
        type         = string
        identity_ids = optional(set(string))
      }))
    }), {})
    site_config = optional(object({
      always_on                         = optional(bool, true)
      ftps_state                        = optional(string, "Disabled")
      minimum_tls_version               = optional(string, "1.2")
      http2_enabled                     = optional(bool, true)
      health_check_path                 = optional(string)
      health_check_eviction_time_in_min = optional(number)
      app_command_line                  = optional(string)
      application_stack = optional(object({
        node_version        = optional(string)
        python_version      = optional(string)
        dotnet_version      = optional(string)
        java_version        = optional(string)
        java_server         = optional(string)
        java_server_version = optional(string)
        docker_image_name   = optional(string)
        docker_registry_url = optional(string)
      }))
    }), {})
    app_settings = optional(map(string), {})
    tags         = optional(map(string), {})
  }))
  default = {}
}

variable "storage_accounts" {
  description = "Map of application Storage Accounts managed via modules/storage-account, keyed by stable logical key."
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
  description = "Default tags applied to resources in the paas stack."
  type        = map(string)
  default = {
    managed_by = "terraform"
    layer      = "paas"
  }
}

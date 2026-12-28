variable "name" {
  description = "Globally unique name of the Linux Web App."
  type        = string

  validation {
    condition     = can(regex("^[a-zA-Z0-9][a-zA-Z0-9-]{0,58}[a-zA-Z0-9]$", var.name))
    error_message = "Web App name must be 2-60 alphanumeric characters or hyphens, and cannot start or end with a hyphen."
  }
}

variable "resource_group_name" {
  description = "Name of the resource group containing the Linux Web App."
  type        = string

  validation {
    condition     = length(trimspace(var.resource_group_name)) > 0
    error_message = "resource_group_name must not be empty."
  }
}

variable "location" {
  description = "Azure region where the Linux Web App exists."
  type        = string

  validation {
    condition     = length(trimspace(var.location)) > 0
    error_message = "location must not be empty."
  }
}

variable "service_plan_id" {
  description = "Resource ID of the App Service Plan hosting this Linux Web App."
  type        = string

  validation {
    condition     = length(trimspace(var.service_plan_id)) > 0
    error_message = "service_plan_id must not be empty."
  }
}

variable "config" {
  description = "Top-level Linux Web App configuration. Secure defaults are set for new apps; for brownfield imports, pass live values explicitly when they differ to avoid diffs."
  type = object({
    https_only                    = optional(bool, true)
    enabled                       = optional(bool, true)
    client_affinity_enabled       = optional(bool, false)
    public_network_access_enabled = optional(bool, true)
    virtual_network_subnet_id     = optional(string)
    identity = optional(object({
      type         = string
      identity_ids = optional(set(string))
    }))
  })
  default = {}
}

variable "site_config" {
  description = "Linux Web App site_config object."
  type = object({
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
  })
  default = {}

  validation {
    condition     = contains(["AllAllowed", "FtpsOnly", "Disabled"], var.site_config.ftps_state)
    error_message = "site_config.ftps_state must be 'AllAllowed', 'FtpsOnly', or 'Disabled'."
  }

  validation {
    condition     = contains(["1.0", "1.1", "1.2", "1.3"], var.site_config.minimum_tls_version)
    error_message = "site_config.minimum_tls_version must be one of '1.0', '1.1', '1.2', or '1.3'."
  }
}

variable "app_settings" {
  description = "Map of non-secret App Service application settings. Store sensitive values as Key Vault references rather than plaintext."
  type        = map(string)
  default     = {}
}

variable "tags" {
  description = "Tags to apply to the Linux Web App."
  type        = map(string)
  default     = {}
}

variable "subscription_id" {
  description = "Target Azure subscription ID (UUID)."
  type        = string

  validation {
    condition     = can(regex("^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$", var.subscription_id))
    error_message = "subscription_id must be a valid UUID."
  }
}

variable "location" {
  description = "Azure region for bootstrap resources (e.g. eastus2, westeurope)."
  type        = string

  validation {
    condition     = length(trimspace(var.location)) > 0
    error_message = "location must not be empty."
  }
}

variable "resource_group_name" {
  description = "Name of the resource group that holds the Terraform state storage account, identities, and runners."
  type        = string
  default     = "rg-platform-tfstate"

  validation {
    condition     = can(regex("^[a-zA-Z0-9._()-]{1,90}$", var.resource_group_name))
    error_message = "resource_group_name must be 1-90 characters using Azure-valid characters."
  }
}

variable "state_storage_account_name" {
  description = "Globally unique name for the remote state storage account (3-24 lowercase letters and digits)."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9]{3,24}$", var.state_storage_account_name))
    error_message = "state_storage_account_name must be 3-24 lowercase alphanumeric characters."
  }
}

variable "state_container_name" {
  description = "Blob container name used to store per-stack Terraform state files."
  type        = string
  default     = "tfstate"

  validation {
    condition     = can(regex("^[a-z0-9]([a-z0-9-]{1,61}[a-z0-9])?$", var.state_container_name))
    error_message = "state_container_name must be 3-63 lowercase alphanumeric characters or hyphens."
  }
}

variable "enable_private_endpoint" {
  description = "Whether to create a Blob Private Endpoint for the state storage account. Off by default."
  type        = bool
  default     = false
}

variable "private_endpoint_subnet_id" {
  description = "Subnet resource ID for the optional state storage Private Endpoint. Required when enable_private_endpoint is true."
  type        = string
  default     = null

  validation {
    condition     = var.private_endpoint_subnet_id == null ? true : can(regex("^/subscriptions/[^/]+/resourceGroups/[^/]+/providers/Microsoft\\.Network/virtualNetworks/[^/]+/subnets/[^/]+$", var.private_endpoint_subnet_id))
    error_message = "private_endpoint_subnet_id must be a valid Azure subnet resource ID when set."
  }
}

variable "private_dns_zone_id" {
  description = "Optional privatelink.blob.core.windows.net Private DNS Zone resource ID to associate with the Private Endpoint."
  type        = string
  default     = null
}

variable "storage_public_network_access_enabled" {
  description = "Whether public network access is allowed on the state storage account. Set to false once private endpoint connectivity and DNS are verified."
  type        = bool
  default     = true
}

variable "runner_subnet_id" {
  description = "Existing Azure subnet resource ID where the two self-hosted GitHub Actions runner VMs will be placed."
  type        = string

  validation {
    condition     = can(regex("^/subscriptions/[^/]+/resourceGroups/[^/]+/providers/Microsoft\\.Network/virtualNetworks/[^/]+/subnets/[^/]+$", var.runner_subnet_id))
    error_message = "runner_subnet_id must be a valid Azure subnet resource ID."
  }
}

variable "runner_vm_size" {
  description = "Azure VM size for the self-hosted GitHub Actions runner VMs."
  type        = string
  default     = "Standard_D2s_v5"
}

variable "runner_admin_username" {
  description = "Admin Linux username for the runner VMs."
  type        = string
  default     = "azureuser"

  validation {
    condition     = can(regex("^[a-z_][a-z0-9_-]{0,31}$", var.runner_admin_username))
    error_message = "runner_admin_username must be a valid POSIX username."
  }
}

variable "runner_ssh_public_key" {
  description = "SSH public key (ssh-ed25519 or ssh-rsa >= 2048-bit) for SSH access to the runner VMs. Password auth is disabled."
  type        = string

  validation {
    condition     = can(regex("^(ssh-ed25519|ssh-rsa) ", var.runner_ssh_public_key))
    error_message = "runner_ssh_public_key must start with 'ssh-ed25519 ' or 'ssh-rsa '."
  }
}

variable "github_repository_url" {
  description = "GitHub repository URL where runners register (e.g. https://github.com/<org>/<repo>)."
  type        = string

  validation {
    condition     = can(regex("^https://github\\.com/[^/]+/[^/]+$", var.github_repository_url))
    error_message = "github_repository_url must match https://github.com/<org>/<repo>."
  }
}

variable "tf_plan_runner_registration_token" {
  description = "Short-lived GitHub Actions runner registration token for the tf-plan runner VM. Never commit this value."
  type        = string
  sensitive   = true

  validation {
    condition     = length(trimspace(var.tf_plan_runner_registration_token)) > 0
    error_message = "tf_plan_runner_registration_token must not be empty."
  }
}

variable "tf_apply_runner_registration_token" {
  description = "Short-lived GitHub Actions runner registration token for the tf-apply runner VM. Never commit this value."
  type        = string
  sensitive   = true

  validation {
    condition     = length(trimspace(var.tf_apply_runner_registration_token)) > 0
    error_message = "tf_apply_runner_registration_token must not be empty."
  }
}

variable "terraform_version" {
  description = "Pinned Terraform CLI version installed on runner VMs by cloud-init."
  type        = string
  default     = "1.9.8"

  validation {
    condition     = can(regex("^[0-9]+\\.[0-9]+\\.[0-9]+$", var.terraform_version))
    error_message = "terraform_version must be a semantic version X.Y.Z."
  }
}

variable "tflint_version" {
  description = "Pinned tflint version installed on runner VMs by cloud-init."
  type        = string
  default     = "0.53.0"

  validation {
    condition     = can(regex("^[0-9]+\\.[0-9]+\\.[0-9]+$", var.tflint_version))
    error_message = "tflint_version must be a semantic version X.Y.Z."
  }
}

variable "checkov_version" {
  description = "Pinned Checkov version installed on runner VMs by cloud-init."
  type        = string
  default     = "3.2.257"

  validation {
    condition     = can(regex("^[0-9]+\\.[0-9]+\\.[0-9]+$", var.checkov_version))
    error_message = "checkov_version must be a semantic version X.Y.Z."
  }
}

variable "aztfexport_version" {
  description = "Pinned aztfexport version installed on runner VMs by cloud-init."
  type        = string
  default     = "0.15.0"

  validation {
    condition     = can(regex("^[0-9]+\\.[0-9]+\\.[0-9]+$", var.aztfexport_version))
    error_message = "aztfexport_version must be a semantic version X.Y.Z."
  }
}

variable "github_runner_version" {
  description = "Pinned GitHub Actions self-hosted runner agent version installed by cloud-init."
  type        = string
  default     = "2.320.0"

  validation {
    condition     = can(regex("^[0-9]+\\.[0-9]+\\.[0-9]+$", var.github_runner_version))
    error_message = "github_runner_version must be a semantic version X.Y.Z."
  }
}

variable "tags" {
  description = "Tags applied to all bootstrap resources."
  type        = map(string)
  default = {
    managed_by = "terraform"
    layer      = "bootstrap"
  }
}

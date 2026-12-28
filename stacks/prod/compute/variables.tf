variable "subscription_id" {
  description = "Target Azure subscription ID (UUID)."
  type        = string

  validation {
    condition     = can(regex("^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$", var.subscription_id))
    error_message = "subscription_id must be a valid UUID."
  }
}

variable "location" {
  description = "Primary Azure region for compute resources."
  type        = string
}

variable "compute_resource_group_name" {
  description = "Resource group name holding production Linux virtual machines."
  type        = string
}

variable "linux_virtual_machines" {
  description = "Map of Linux Virtual Machines managed via modules/linux-virtual-machine, keyed by stable logical key."
  type = map(object({
    name                = string
    resource_group_name = optional(string)
    location            = optional(string)
    nic = object({
      name                           = string
      subnet_id                      = string
      ip_config_name                 = optional(string, "internal")
      private_ip_address_allocation  = optional(string, "Dynamic")
      private_ip_address             = optional(string)
      public_ip_address_id           = optional(string)
      ip_forwarding_enabled          = optional(bool, false)
      accelerated_networking_enabled = optional(bool, false)
      dns_servers                    = optional(list(string))
    })
    vm = object({
      size                            = string
      admin_username                  = string
      computer_name                   = optional(string)
      zone                            = optional(string)
      disable_password_authentication = optional(bool, true)
      admin_password                  = optional(string)
      allow_extension_operations      = optional(bool, true)
      patch_mode                      = optional(string, "ImageDefault")
      patch_assessment_mode           = optional(string, "ImageDefault")
      provision_vm_agent              = optional(bool, true)
      source_image_id                 = optional(string)
      source_image_reference = optional(object({
        publisher = string
        offer     = string
        sku       = string
        version   = string
      }))
      admin_ssh_key = optional(object({
        username   = string
        public_key = string
      }))
      os_disk = object({
        name                      = optional(string)
        caching                   = optional(string, "ReadWrite")
        storage_account_type      = optional(string, "Standard_LRS")
        disk_size_gb              = optional(number)
        write_accelerator_enabled = optional(bool, false)
      })
      identity = optional(object({
        type         = string
        identity_ids = optional(set(string))
      }))
      boot_diagnostics = optional(object({
        storage_account_uri = optional(string)
      }))
    })
    data_disks = optional(map(object({
      name                 = string
      storage_account_type = optional(string, "StandardSSD_LRS")
      disk_size_gb         = number
      lun                  = number
      caching              = optional(string, "None")
      create_option        = optional(string, "Empty")
      zone                 = optional(string)
    })), {})
    tags = optional(map(string), {})
  }))
  default = {}
}

variable "tags" {
  description = "Default tags applied to resources in the compute stack."
  type        = map(string)
  default = {
    managed_by = "terraform"
    layer      = "compute"
  }
}

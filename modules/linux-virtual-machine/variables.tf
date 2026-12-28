variable "name" {
  description = "Name of the Linux Virtual Machine."
  type        = string

  validation {
    condition     = can(regex("^[a-zA-Z0-9][a-zA-Z0-9._-]{0,62}[a-zA-Z0-9]$", var.name))
    error_message = "VM name must be 2-64 characters and start/end with alphanumeric characters."
  }
}

variable "resource_group_name" {
  description = "Name of the resource group containing the VM, NIC, and data disks."
  type        = string

  validation {
    condition     = length(trimspace(var.resource_group_name)) > 0
    error_message = "resource_group_name must not be empty."
  }
}

variable "location" {
  description = "Azure region where the VM exists."
  type        = string

  validation {
    condition     = length(trimspace(var.location)) > 0
    error_message = "location must not be empty."
  }
}

variable "nic" {
  description = "Primary network interface configuration."
  type = object({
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

  validation {
    condition     = contains(["Dynamic", "Static"], var.nic.private_ip_address_allocation)
    error_message = "nic.private_ip_address_allocation must be 'Dynamic' or 'Static'."
  }

  validation {
    condition     = var.nic.private_ip_address_allocation != "Static" || var.nic.private_ip_address != null
    error_message = "nic.private_ip_address must be set when private_ip_address_allocation is 'Static'."
  }
}

variable "vm" {
  description = "Linux Virtual Machine configuration object. Defaults align with hashicorp/azurerm 4.x defaults."
  type = object({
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

  validation {
    condition     = var.vm.source_image_id != null || var.vm.source_image_reference != null
    error_message = "One of vm.source_image_id or vm.source_image_reference must be provided."
  }

  validation {
    condition     = contains(["None", "ReadOnly", "ReadWrite"], var.vm.os_disk.caching)
    error_message = "vm.os_disk.caching must be 'None', 'ReadOnly', or 'ReadWrite'."
  }

  validation {
    condition     = contains(["Standard_LRS", "StandardSSD_LRS", "Premium_LRS", "StandardSSD_ZRS", "Premium_ZRS"], var.vm.os_disk.storage_account_type)
    error_message = "vm.os_disk.storage_account_type must be a valid Azure managed disk SKU."
  }
}

variable "data_disks" {
  description = "Optional map of managed data disks to create and attach, keyed by a stable logical key."
  type = map(object({
    name                 = string
    storage_account_type = optional(string, "StandardSSD_LRS")
    disk_size_gb         = number
    lun                  = number
    caching              = optional(string, "None")
    create_option        = optional(string, "Empty")
    zone                 = optional(string)
  }))
  default = {}

  validation {
    condition = alltrue([
      for k, d in var.data_disks : d.lun >= 0 && d.lun <= 63
    ])
    error_message = "Every data disk LUN must be between 0 and 63."
  }

  validation {
    condition = alltrue([
      for k, d in var.data_disks : contains(["None", "ReadOnly", "ReadWrite"], d.caching)
    ])
    error_message = "Every data disk caching value must be 'None', 'ReadOnly', or 'ReadWrite'."
  }
}

variable "tags" {
  description = "Tags to apply to the VM, NIC, and managed data disks."
  type        = map(string)
  default     = {}
}

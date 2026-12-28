resource "azurerm_network_interface" "this" {
  name                           = var.nic.name
  location                       = var.location
  resource_group_name            = var.resource_group_name
  ip_forwarding_enabled          = var.nic.ip_forwarding_enabled
  accelerated_networking_enabled = var.nic.accelerated_networking_enabled
  dns_servers                    = var.nic.dns_servers

  ip_configuration {
    name                          = var.nic.ip_config_name
    subnet_id                     = var.nic.subnet_id
    private_ip_address_allocation = var.nic.private_ip_address_allocation
    private_ip_address            = var.nic.private_ip_address
    public_ip_address_id          = var.nic.public_ip_address_id
  }

  tags = var.tags
}

resource "azurerm_linux_virtual_machine" "this" {
  name                            = var.name
  resource_group_name             = var.resource_group_name
  location                        = var.location
  size                            = var.vm.size
  admin_username                  = var.vm.admin_username
  computer_name                   = var.vm.computer_name
  zone                            = var.vm.zone
  disable_password_authentication = var.vm.disable_password_authentication
  admin_password                  = var.vm.admin_password
  allow_extension_operations      = var.vm.allow_extension_operations
  patch_mode                      = var.vm.patch_mode
  patch_assessment_mode           = var.vm.patch_assessment_mode
  provision_vm_agent              = var.vm.provision_vm_agent
  source_image_id                 = var.vm.source_image_id
  network_interface_ids           = [azurerm_network_interface.this.id]

  os_disk {
    name                      = var.vm.os_disk.name
    caching                   = var.vm.os_disk.caching
    storage_account_type      = var.vm.os_disk.storage_account_type
    disk_size_gb              = var.vm.os_disk.disk_size_gb
    write_accelerator_enabled = var.vm.os_disk.write_accelerator_enabled
  }

  dynamic "source_image_reference" {
    for_each = var.vm.source_image_reference != null ? { default = var.vm.source_image_reference } : {}
    content {
      publisher = source_image_reference.value.publisher
      offer     = source_image_reference.value.offer
      sku       = source_image_reference.value.sku
      version   = source_image_reference.value.version
    }
  }

  dynamic "admin_ssh_key" {
    for_each = var.vm.admin_ssh_key != null ? { default = var.vm.admin_ssh_key } : {}
    content {
      username   = admin_ssh_key.value.username
      public_key = admin_ssh_key.value.public_key
    }
  }

  dynamic "identity" {
    for_each = var.vm.identity != null ? { default = var.vm.identity } : {}
    content {
      type         = identity.value.type
      identity_ids = identity.value.identity_ids
    }
  }

  dynamic "boot_diagnostics" {
    for_each = var.vm.boot_diagnostics != null ? { default = var.vm.boot_diagnostics } : {}
    content {
      storage_account_uri = boot_diagnostics.value.storage_account_uri
    }
  }

  tags = var.tags

  lifecycle {
    # Azure never returns admin_password on refresh; ignoring it prevents
    # permanent diffs on brownfield VMs that were originally built with passwords.
    ignore_changes = [admin_password]
  }
}

resource "azurerm_managed_disk" "data" {
  for_each = var.data_disks

  name                 = each.value.name
  location             = var.location
  resource_group_name  = var.resource_group_name
  storage_account_type = each.value.storage_account_type
  create_option        = each.value.create_option
  disk_size_gb         = each.value.disk_size_gb
  zone                 = each.value.zone
  tags                 = var.tags
}

resource "azurerm_virtual_machine_data_disk_attachment" "data" {
  for_each = var.data_disks

  managed_disk_id    = azurerm_managed_disk.data[each.key].id
  virtual_machine_id = azurerm_linux_virtual_machine.this.id
  lun                = each.value.lun
  caching            = each.value.caching
}

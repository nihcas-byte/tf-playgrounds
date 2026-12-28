mock_provider "azurerm" {}

run "plan_vm_with_data_disk" {
  command = plan

  variables {
    name                = "vm-app-test-01"
    resource_group_name = "rg-compute-test"
    location            = "eastus2"

    nic = {
      name      = "nic-vm-app-test-01"
      subnet_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-net/providers/Microsoft.Network/virtualNetworks/vnet-hub/subnets/snet-app"
    }

    vm = {
      size           = "Standard_D2s_v5"
      admin_username = "azureuser"
      os_disk = {
        name                 = "osdisk-vm-app-test-01"
        storage_account_type = "StandardSSD_LRS"
      }
      source_image_reference = {
        publisher = "Canonical"
        offer     = "ubuntu-24_04-lts"
        sku       = "server"
        version   = "latest"
      }
    }

    data_disks = {
      data = {
        name         = "datadisk-vm-app-test-01-01"
        disk_size_gb = 32
        lun          = 0
      }
    }
  }

  assert {
    condition     = azurerm_linux_virtual_machine.this.disable_password_authentication == true
    error_message = "Expected disable_password_authentication to default to true."
  }

  assert {
    condition     = azurerm_managed_disk.data["data"].disk_size_gb == 32
    error_message = "Expected data disk size to be 32 GB."
  }
}

run "reject_missing_image" {
  command = plan

  variables {
    name                = "vm-app-test-02"
    resource_group_name = "rg-compute-test"
    location            = "eastus2"

    nic = {
      name      = "nic-vm-app-test-02"
      subnet_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-net/providers/Microsoft.Network/virtualNetworks/vnet-hub/subnets/snet-app"
    }

    vm = {
      size           = "Standard_D2s_v5"
      admin_username = "azureuser"
      os_disk = {
        name = "osdisk-vm-app-test-02"
      }
    }
  }

  expect_failures = [
    var.vm
  ]
}

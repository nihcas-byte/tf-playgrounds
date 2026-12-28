module "linux_virtual_machine" {
  source = "../../"

  name                = "vm-app-example-01"
  resource_group_name = "rg-compute-example"
  location            = "eastus2"

  nic = {
    name      = "nic-vm-app-example-01"
    subnet_id = "/subscriptions/<subscription-id>/resourceGroups/<network-rg>/providers/Microsoft.Network/virtualNetworks/<vnet-name>/subnets/<subnet-name>"
  }

  vm = {
    size           = "Standard_D2s_v5"
    admin_username = "azureuser"
    admin_ssh_key = {
      username   = "azureuser"
      public_key = "ssh-ed25519 <ssh-public-key-body> example"
    }
    os_disk = {
      name                 = "osdisk-vm-app-example-01"
      caching              = "ReadWrite"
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
    app_data = {
      name         = "datadisk-vm-app-example-01-01"
      disk_size_gb = 64
      lun          = 0
    }
  }

  tags = {
    environment = "example"
    managed_by  = "terraform"
  }
}

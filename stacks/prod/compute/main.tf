resource "azurerm_resource_group" "compute" {
  name     = var.compute_resource_group_name
  location = var.location
  tags     = var.tags
}

module "linux_virtual_machine" {
  source   = "../../../modules/linux-virtual-machine"
  for_each = var.linux_virtual_machines

  name                = each.value.name
  resource_group_name = coalesce(each.value.resource_group_name, azurerm_resource_group.compute.name)
  location            = coalesce(each.value.location, azurerm_resource_group.compute.location)
  nic                 = each.value.nic
  vm                  = each.value.vm
  data_disks          = each.value.data_disks
  tags                = merge(var.tags, each.value.tags)
}

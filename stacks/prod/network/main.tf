locals {
  subnet_nsg_associations = {
    for k, subnet in var.hub_subnets : k => subnet.nsg_key
    if subnet.nsg_key != null
  }
}

# Singletons: network resource group, hub VNet, firewall public IP, and firewall.
resource "azurerm_resource_group" "network" {
  name     = var.network_resource_group_name
  location = var.location
  tags     = var.tags
}

resource "azurerm_virtual_network" "hub" {
  name                = var.hub_vnet_name
  location            = azurerm_resource_group.network.location
  resource_group_name = azurerm_resource_group.network.name
  address_space       = var.hub_vnet_address_space
  tags                = var.tags
}

resource "azurerm_subnet" "hub" {
  for_each = var.hub_subnets

  name                 = each.value.name
  resource_group_name  = azurerm_resource_group.network.name
  virtual_network_name = azurerm_virtual_network.hub.name
  address_prefixes     = each.value.address_prefixes
}

resource "azurerm_public_ip" "firewall" {
  name                = var.firewall_public_ip_name
  location            = azurerm_resource_group.network.location
  resource_group_name = azurerm_resource_group.network.name
  allocation_method   = "Static"
  sku                 = "Standard"
  tags                = var.tags
}

resource "azurerm_firewall" "hub" {
  name                = var.firewall_name
  location            = azurerm_resource_group.network.location
  resource_group_name = azurerm_resource_group.network.name
  sku_name            = "AZFW_VNet"
  sku_tier            = var.firewall_sku_tier

  ip_configuration {
    name                 = "configuration"
    subnet_id            = azurerm_subnet.hub[var.firewall_subnet_key].id
    public_ip_address_id = azurerm_public_ip.firewall.id
  }

  tags = var.tags
}

# Repeated resources: NSGs managed via the single-instance module with for_each.
module "nsg" {
  source   = "../../../modules/nsg"
  for_each = var.nsgs

  name                = each.value.name
  resource_group_name = coalesce(each.value.resource_group_name, azurerm_resource_group.network.name)
  location            = coalesce(each.value.location, azurerm_resource_group.network.location)
  rules               = each.value.rules
  tags                = merge(var.tags, each.value.tags)
}

resource "azurerm_subnet_network_security_group_association" "hub" {
  for_each = local.subnet_nsg_associations

  subnet_id                 = azurerm_subnet.hub[each.key].id
  network_security_group_id = module.nsg[each.value].id
}

# Singletons are modeled as plain resources. Repeated resource types use
# single-instance modules invoked with for_each over map variables.

resource "azurerm_resource_group" "shared" {
  name     = var.shared_resource_group_name
  location = var.location
  tags     = var.tags
}

resource "azurerm_log_analytics_workspace" "central" {
  name                = var.log_analytics_workspace_name
  location            = azurerm_resource_group.shared.location
  resource_group_name = azurerm_resource_group.shared.name
  sku                 = "PerGB2018"
  retention_in_days   = var.log_analytics_retention_days
  tags                = var.tags
}

resource "azurerm_key_vault" "platform" {
  name                       = var.key_vault_name
  location                   = azurerm_resource_group.shared.location
  resource_group_name        = azurerm_resource_group.shared.name
  tenant_id                  = var.tenant_id
  sku_name                   = "standard"
  rbac_authorization_enabled = true
  soft_delete_retention_days = 90
  purge_protection_enabled   = true
  tags                       = var.tags
}

module "storage_account" {
  source   = "../../../modules/storage-account"
  for_each = var.storage_accounts

  name                = each.value.name
  resource_group_name = coalesce(each.value.resource_group_name, azurerm_resource_group.shared.name)
  location            = coalesce(each.value.location, azurerm_resource_group.shared.location)
  config              = each.value.config
  containers          = each.value.containers
  tags                = merge(var.tags, each.value.tags)
}

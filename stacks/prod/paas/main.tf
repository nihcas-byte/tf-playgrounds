resource "azurerm_resource_group" "paas" {
  name     = var.paas_resource_group_name
  location = var.location
  tags     = var.tags
}

resource "azurerm_service_plan" "shared" {
  name                = var.service_plan_name
  resource_group_name = azurerm_resource_group.paas.name
  location            = azurerm_resource_group.paas.location
  os_type             = "Linux"
  sku_name            = var.service_plan_sku_name
  tags                = var.tags
}

module "linux_web_app" {
  source   = "../../../modules/linux-web-app"
  for_each = var.linux_web_apps

  name                = each.value.name
  resource_group_name = coalesce(each.value.resource_group_name, azurerm_resource_group.paas.name)
  location            = coalesce(each.value.location, azurerm_resource_group.paas.location)
  service_plan_id     = coalesce(each.value.service_plan_id, azurerm_service_plan.shared.id)
  config              = each.value.config
  site_config         = each.value.site_config
  app_settings        = each.value.app_settings
  tags                = merge(var.tags, each.value.tags)
}

module "storage_account" {
  source   = "../../../modules/storage-account"
  for_each = var.storage_accounts

  name                = each.value.name
  resource_group_name = coalesce(each.value.resource_group_name, azurerm_resource_group.paas.name)
  location            = coalesce(each.value.location, azurerm_resource_group.paas.location)
  config              = each.value.config
  containers          = each.value.containers
  tags                = merge(var.tags, each.value.tags)
}

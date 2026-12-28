resource "azurerm_storage_account" "this" {
  name                              = var.name
  resource_group_name               = var.resource_group_name
  location                          = var.location
  account_tier                      = var.config.account_tier
  account_replication_type          = var.config.account_replication_type
  account_kind                      = var.config.account_kind
  access_tier                       = var.config.access_tier
  min_tls_version                   = var.config.min_tls_version
  https_traffic_only_enabled        = var.config.https_traffic_only_enabled
  shared_access_key_enabled         = var.config.shared_access_key_enabled
  allow_nested_items_to_be_public   = var.config.allow_nested_items_to_be_public
  default_to_oauth_authentication   = var.config.default_to_oauth_authentication
  cross_tenant_replication_enabled  = var.config.cross_tenant_replication_enabled
  public_network_access_enabled     = var.config.public_network_access_enabled
  is_hns_enabled                    = var.config.is_hns_enabled
  infrastructure_encryption_enabled = var.config.infrastructure_encryption_enabled

  dynamic "blob_properties" {
    for_each = var.config.blob_properties != null ? { default = var.config.blob_properties } : {}
    content {
      versioning_enabled       = blob_properties.value.versioning_enabled
      change_feed_enabled      = blob_properties.value.change_feed_enabled
      last_access_time_enabled = blob_properties.value.last_access_time_enabled

      dynamic "delete_retention_policy" {
        for_each = blob_properties.value.delete_retention_days != null ? { default = blob_properties.value.delete_retention_days } : {}
        content {
          days                     = delete_retention_policy.value
          permanent_delete_enabled = blob_properties.value.delete_retention_permanent_delete_allowed
        }
      }

      dynamic "container_delete_retention_policy" {
        for_each = blob_properties.value.container_delete_retention_days != null ? { default = blob_properties.value.container_delete_retention_days } : {}
        content {
          days = container_delete_retention_policy.value
        }
      }
    }
  }

  dynamic "network_rules" {
    for_each = var.config.network_rules != null ? { default = var.config.network_rules } : {}
    content {
      default_action             = network_rules.value.default_action
      bypass                     = network_rules.value.bypass
      ip_rules                   = network_rules.value.ip_rules
      virtual_network_subnet_ids = network_rules.value.virtual_network_subnet_ids
    }
  }

  tags = var.tags
}

resource "azurerm_storage_container" "containers" {
  for_each = var.containers

  name                  = each.value.name
  storage_account_id    = azurerm_storage_account.this.id
  container_access_type = each.value.container_access_type
}

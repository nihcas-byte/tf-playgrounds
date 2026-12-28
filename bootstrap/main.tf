data "azurerm_subscription" "current" {
  subscription_id = var.subscription_id
}

locals {
  private_endpoint_config = var.enable_private_endpoint ? {
    default = {
      subnet_id           = var.private_endpoint_subnet_id
      private_dns_zone_id = var.private_dns_zone_id
    }
  } : {}

  identities = {
    tf_plan = {
      name              = "id-tf-plan"
      subscription_role = "Reader"
    }
    tf_apply = {
      name              = "id-tf-apply"
      subscription_role = "Contributor"
    }
  }

  runners = {
    plan = {
      vm_name            = "vm-gh-runner-tf-plan"
      nic_name           = "nic-gh-runner-tf-plan"
      label              = "tf-plan"
      identity_key       = "tf_plan"
      registration_token = var.tf_plan_runner_registration_token
    }
    apply = {
      vm_name            = "vm-gh-runner-tf-apply"
      nic_name           = "nic-gh-runner-tf-apply"
      label              = "tf-apply"
      identity_key       = "tf_apply"
      registration_token = var.tf_apply_runner_registration_token
    }
  }
}

# ------------------------------------------------------------------------------
# State Storage
# ------------------------------------------------------------------------------

resource "azurerm_resource_group" "this" {
  name     = var.resource_group_name
  location = var.location
  tags     = var.tags
}

resource "azurerm_storage_account" "tfstate" {
  name                             = var.state_storage_account_name
  resource_group_name              = azurerm_resource_group.this.name
  location                         = azurerm_resource_group.this.location
  account_kind                     = "StorageV2"
  account_tier                     = "Standard"
  account_replication_type         = "GRS"
  min_tls_version                  = "TLS1_2"
  https_traffic_only_enabled       = true
  shared_access_key_enabled        = false
  allow_nested_items_to_be_public  = false
  default_to_oauth_authentication  = true
  cross_tenant_replication_enabled = false
  local_user_enabled               = false
  public_network_access_enabled    = var.storage_public_network_access_enabled

  blob_properties {
    versioning_enabled = true

    delete_retention_policy {
      days = 30
    }

    container_delete_retention_policy {
      days = 30
    }
  }

  tags = var.tags
}

resource "azurerm_storage_container" "tfstate" {
  name                  = var.state_container_name
  storage_account_id    = azurerm_storage_account.tfstate.id
  container_access_type = "private"
}

resource "azurerm_private_endpoint" "tfstate" {
  for_each = local.private_endpoint_config

  name                = "pe-${var.state_storage_account_name}-blob"
  location            = azurerm_resource_group.this.location
  resource_group_name = azurerm_resource_group.this.name
  subnet_id           = each.value.subnet_id

  private_service_connection {
    name                           = "psc-${var.state_storage_account_name}-blob"
    private_connection_resource_id = azurerm_storage_account.tfstate.id
    is_manual_connection           = false
    subresource_names              = ["blob"]
  }

  dynamic "private_dns_zone_group" {
    for_each = each.value.private_dns_zone_id != null ? { default = each.value.private_dns_zone_id } : {}
    content {
      name                 = "pdzg-blob"
      private_dns_zone_ids = [private_dns_zone_group.value]
    }
  }

  tags = var.tags

  lifecycle {
    precondition {
      condition     = each.value.subnet_id != null
      error_message = "private_endpoint_subnet_id must be provided when enable_private_endpoint is true."
    }
  }
}

# ------------------------------------------------------------------------------
# User-Assigned Managed Identities & RBAC
# ------------------------------------------------------------------------------

resource "azurerm_user_assigned_identity" "runners" {
  for_each = local.identities

  name                = each.value.name
  resource_group_name = azurerm_resource_group.this.name
  location            = azurerm_resource_group.this.location
  tags                = var.tags
}

resource "azurerm_role_assignment" "subscription" {
  for_each = local.identities

  scope                = data.azurerm_subscription.current.id
  role_definition_name = each.value.subscription_role
  principal_id         = azurerm_user_assigned_identity.runners[each.key].principal_id
}

resource "azurerm_role_assignment" "tfstate_container" {
  for_each = local.identities

  # In azurerm 4.x with storage_account_id set on azurerm_storage_container,
  # .id is the Azure Resource Manager ID suitable for RBAC scope.
  scope                = azurerm_storage_container.tfstate.id
  role_definition_name = "Storage Blob Data Contributor"
  principal_id         = azurerm_user_assigned_identity.runners[each.key].principal_id
}

# ------------------------------------------------------------------------------
# Self-Hosted GitHub Actions Runner VMs (no public IP, SSH key only)
# ------------------------------------------------------------------------------

resource "azurerm_network_interface" "runner" {
  for_each = local.runners

  name                = each.value.nic_name
  location            = azurerm_resource_group.this.location
  resource_group_name = azurerm_resource_group.this.name

  ip_configuration {
    name                          = "internal"
    subnet_id                     = var.runner_subnet_id
    private_ip_address_allocation = "Dynamic"
  }

  tags = var.tags
}

resource "azurerm_linux_virtual_machine" "runner" {
  for_each = local.runners

  name                            = each.value.vm_name
  resource_group_name             = azurerm_resource_group.this.name
  location                        = azurerm_resource_group.this.location
  size                            = var.runner_vm_size
  admin_username                  = var.runner_admin_username
  disable_password_authentication = true
  allow_extension_operations      = false
  network_interface_ids           = [azurerm_network_interface.runner[each.key].id]

  admin_ssh_key {
    username   = var.runner_admin_username
    public_key = var.runner_ssh_public_key
  }

  identity {
    type         = "UserAssigned"
    identity_ids = [azurerm_user_assigned_identity.runners[each.value.identity_key].id]
  }

  os_disk {
    name                 = "osdisk-${each.value.vm_name}"
    caching              = "ReadWrite"
    storage_account_type = "StandardSSD_LRS"
  }

  source_image_reference {
    publisher = "Canonical"
    offer     = "ubuntu-24_04-lts"
    sku       = "server"
    version   = "latest"
  }

  custom_data = base64encode(templatefile("${path.module}/cloud-init.tftpl", {
    terraform_version         = var.terraform_version
    tflint_version            = var.tflint_version
    checkov_version           = var.checkov_version
    aztfexport_version        = var.aztfexport_version
    github_runner_version     = var.github_runner_version
    runner_name               = each.value.vm_name
    runner_label              = each.value.label
    github_repo_url           = var.github_repository_url
    runner_registration_token = each.value.registration_token
  }))

  tags = var.tags

  lifecycle {
    # Registration tokens are short-lived and cloud-init runs only at initial boot.
    # Replace the VM to re-bootstrap (see docs/runbooks/replace-runner.md).
    ignore_changes = [custom_data]
  }
}

mock_provider "azurerm" {}

run "plan_secure_defaults" {
  command = plan

  variables {
    name                = "sttestsecure01"
    resource_group_name = "rg-shared-test"
    location            = "eastus2"
    containers = {
      logs = {
        name = "logs"
      }
    }
  }

  assert {
    condition     = azurerm_storage_account.this.min_tls_version == "TLS1_2"
    error_message = "Expected default min_tls_version to be TLS1_2."
  }

  assert {
    condition     = azurerm_storage_account.this.shared_access_key_enabled == false
    error_message = "Expected shared_access_key_enabled to default to false."
  }

  assert {
    condition     = azurerm_storage_account.this.allow_nested_items_to_be_public == false
    error_message = "Expected allow_nested_items_to_be_public to default to false."
  }
}

run "reject_invalid_storage_name" {
  command = plan

  variables {
    name                = "Invalid-Name!"
    resource_group_name = "rg-shared-test"
    location            = "eastus2"
  }

  expect_failures = [
    var.name
  ]
}

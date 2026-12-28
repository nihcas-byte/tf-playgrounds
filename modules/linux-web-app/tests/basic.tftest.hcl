mock_provider "azurerm" {}

run "plan_secure_web_app" {
  command = plan

  variables {
    name                = "app-test-web-01"
    resource_group_name = "rg-paas-test"
    location            = "eastus2"
    service_plan_id     = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-paas-test/providers/Microsoft.Web/serverFarms/asp-test"
    site_config = {
      application_stack = {
        python_version = "3.12"
      }
    }
    app_settings = {
      LOG_LEVEL = "INFO"
    }
  }

  assert {
    condition     = azurerm_linux_web_app.this.https_only == true
    error_message = "Expected https_only to default to true."
  }

  assert {
    condition     = azurerm_linux_web_app.this.site_config[0].ftps_state == "Disabled"
    error_message = "Expected ftps_state to default to Disabled."
  }

  assert {
    condition     = azurerm_linux_web_app.this.site_config[0].minimum_tls_version == "1.2"
    error_message = "Expected minimum_tls_version to default to 1.2."
  }
}

run "reject_invalid_tls" {
  command = plan

  variables {
    name                = "app-test-web-02"
    resource_group_name = "rg-paas-test"
    location            = "eastus2"
    service_plan_id     = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-paas-test/providers/Microsoft.Web/serverFarms/asp-test"
    site_config = {
      minimum_tls_version = "0.9"
    }
  }

  expect_failures = [
    var.site_config
  ]
}

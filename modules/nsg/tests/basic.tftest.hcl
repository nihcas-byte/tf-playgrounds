mock_provider "azurerm" {}

run "plan_nsg_with_rule" {
  command = plan

  variables {
    name                = "nsg-web-test"
    resource_group_name = "rg-network-test"
    location            = "eastus2"
    rules = {
      allow_https = {
        name                       = "allow-https-inbound"
        priority                   = 100
        direction                  = "Inbound"
        access                     = "Allow"
        protocol                   = "Tcp"
        source_port_range          = "*"
        destination_port_range     = "443"
        source_address_prefix      = "Internet"
        destination_address_prefix = "*"
      }
    }
    tags = {
      environment = "test"
    }
  }

  assert {
    condition     = azurerm_network_security_group.this.name == "nsg-web-test"
    error_message = "Expected NSG name to match input variable."
  }

  assert {
    condition     = azurerm_network_security_rule.rules["allow_https"].priority == 100
    error_message = "Expected allow_https rule priority to be 100."
  }
}

run "reject_invalid_priority" {
  command = plan

  variables {
    name                = "nsg-invalid-test"
    resource_group_name = "rg-network-test"
    location            = "eastus2"
    rules = {
      bad_priority = {
        name                       = "bad"
        priority                   = 99
        direction                  = "Inbound"
        access                     = "Allow"
        protocol                   = "Tcp"
        source_port_range          = "*"
        destination_port_range     = "443"
        source_address_prefix      = "*"
        destination_address_prefix = "*"
      }
    }
  }

  expect_failures = [
    var.rules
  ]
}

module "nsg" {
  source = "../../"

  name                = "nsg-web-example"
  resource_group_name = "rg-network-example"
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
    environment = "example"
    managed_by  = "terraform"
  }
}

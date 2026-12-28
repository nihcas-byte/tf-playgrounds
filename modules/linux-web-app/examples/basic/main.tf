module "linux_web_app" {
  source = "../../"

  name                = "app-example-web-01"
  resource_group_name = "rg-paas-example"
  location            = "eastus2"
  service_plan_id     = "/subscriptions/<subscription-id>/resourceGroups/<paas-rg>/providers/Microsoft.Web/serverFarms/<service-plan-name>"

  site_config = {
    application_stack = {
      node_version = "20-lts"
    }
    health_check_path = "/health"
  }

  app_settings = {
    WEBSITE_RUN_FROM_PACKAGE = "1"
    APP_ENV                  = "example"
  }

  tags = {
    environment = "example"
    managed_by  = "terraform"
  }
}

resource "azurerm_linux_web_app" "this" {
  name                          = var.name
  resource_group_name           = var.resource_group_name
  location                      = var.location
  service_plan_id               = var.service_plan_id
  https_only                    = var.config.https_only
  enabled                       = var.config.enabled
  client_affinity_enabled       = var.config.client_affinity_enabled
  public_network_access_enabled = var.config.public_network_access_enabled
  virtual_network_subnet_id     = var.config.virtual_network_subnet_id
  app_settings                  = var.app_settings

  site_config {
    always_on                         = var.site_config.always_on
    ftps_state                        = var.site_config.ftps_state
    minimum_tls_version               = var.site_config.minimum_tls_version
    http2_enabled                     = var.site_config.http2_enabled
    health_check_path                 = var.site_config.health_check_path
    health_check_eviction_time_in_min = var.site_config.health_check_eviction_time_in_min
    app_command_line                  = var.site_config.app_command_line

    dynamic "application_stack" {
      for_each = var.site_config.application_stack != null ? { default = var.site_config.application_stack } : {}
      content {
        node_version        = application_stack.value.node_version
        python_version      = application_stack.value.python_version
        dotnet_version      = application_stack.value.dotnet_version
        java_version        = application_stack.value.java_version
        java_server         = application_stack.value.java_server
        java_server_version = application_stack.value.java_server_version
        docker_image_name   = application_stack.value.docker_image_name
        docker_registry_url = application_stack.value.docker_registry_url
      }
    }
  }

  dynamic "identity" {
    for_each = var.config.identity != null ? { default = var.config.identity } : {}
    content {
      type         = identity.value.type
      identity_ids = identity.value.identity_ids
    }
  }

  tags = var.tags
}

resource "azurerm_log_analytics_workspace" "project" {
  name                = "law-free-workspace"
  location            = azurerm_resource_group.project.location
  resource_group_name = azurerm_resource_group.project.name
  sku                 = "PerGB2018"
  retention_in_days   = 30
}

resource "azurerm_log_analytics_solution" "security_center" {
  solution_name         = "Security"
  location              = azurerm_log_analytics_workspace.project.location
  resource_group_name   = azurerm_resource_group.project.name
  workspace_resource_id = azurerm_log_analytics_workspace.project.id
  workspace_name        = azurerm_log_analytics_workspace.project.name
  plan {
    publisher = "Microsoft"
    product   = "OMSGallery/Security"
  }
}
resource "azurerm_sentinel_log_analytics_workspace_onboarding" "sentinel" {
  workspace_id = azurerm_log_analytics_workspace.project.id
}

resource "azurerm_sentinel_alert_rule_scheduled" "example" {
  name                       = "suspicious-process-detection"
  log_analytics_workspace_id = azurerm_log_analytics_workspace.project.id
  display_name               = "Suspicious Linux Process"
  severity                   = "Medium"
  query                      = <<QUERY
Heartbeat
| where OSType == "Linux"
| summarize LastHeartbeat=max(TimeGenerated) by Computer
QUERY

  query_frequency           = "PT1H"
  query_period              = "PT1H"
  trigger_operator          = "GreaterThan"
  trigger_threshold         = 0
  suppression_enabled       = false
  enabled                   = true
depends_on = [azurerm_sentinel_log_analytics_workspace_onboarding.sentinel]

}
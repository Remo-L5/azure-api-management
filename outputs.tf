#--------------------------------------------------------------
# Outputs
#--------------------------------------------------------------

#--------------------------------------------------------------
# Application Gateway Outputs (only when deploy_keyvault_only = false)
#--------------------------------------------------------------

output "appgw_id" {
  description = "The ID of the Application Gateway"
  value       =module.appgw.resource_id
}

output "appgw_name" {
  description = "The name of the Application Gateway"
  value       =module.appgw.application_gateway_name
}

output "appgw_public_ip" {
  description = "The public IP address of the Application Gateway"
  value       =module.appgw.new_public_ip_address
}

output "appgw_backend_pools" {
  description = "The backend address pools configured on the Application Gateway"
  value       =module.appgw.backend_address_pools
}

#--------------------------------------------------------------
# WAF Policy Output (only when deploy_keyvault_only = false)
#--------------------------------------------------------------

output "waf_policy_id" {
  description = "The ID of the WAF policy"
  value       =azurerm_web_lication_firewall_policy.this[0].id
}

#--------------------------------------------------------------
# Identity Outputs (always available)
#--------------------------------------------------------------
output "appgw_identity_id" {
  description = "The ID of the Application Gateway user assigned identity"
  value       = azurerm_user_assigned_identity.appgw.id
}

#--------------------------------------------------------------
# Network Security Group Outputs (always available)
#--------------------------------------------------------------

output "appgw_nsg_id" {
  description = "The ID of the Application Gateway Network Security Group"
  value       = azurerm_network_security_group.appgw.id
}

output "appgw_nsg_name" {
  description = "The name of the Application Gateway Network Security Group"
  value       = azurerm_network_security_group.appgw.name
}

#--------------------------------------------------------------
# Hosted Sites Outputs (for debugging/validation)
#--------------------------------------------------------------

output "hosted_sites_enabled" {
  description = "List of enabled hosted sites"
  value       = keys(local.enabled_sites)
}

output "backend_pools_configured" {
  description = "Backend pools that will be configured"
  value       = { for k, v in local.backend_address_pools : k => v.name }
}

output "listeners_configured" {
  description = "HTTP listeners that will be configured"
  value       = { for k, v in local.all_http_listeners : k => v.name }
}

output "ssl_certificates_configured" {
  description = "SSL certificates that will be configured"
  value       = { for k, v in local.ssl_certificates : k => v.name }
}
#--------------------------------------------------------------

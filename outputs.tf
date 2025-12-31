#--------------------------------------------------------------
# Outputs
#--------------------------------------------------------------

#--------------------------------------------------------------
# Key Vault Outputs (always available)
#--------------------------------------------------------------

output "keyvault_id" {
  description = "The ID of the Key Vault"
  value       = module.keyvault.resource_id
}

output "keyvault_name" {
  description = "The name of the Key Vault"
  value       = module.keyvault.name
}

output "keyvault_uri" {
  description = "The URI of the Key Vault"
  value       = module.keyvault.uri
}

#--------------------------------------------------------------
# APIM Outputs (only when deploy_keyvault_only = false)
#--------------------------------------------------------------

output "apim_id" {
  description = "The ID of the API Management service"
  value       = var.deploy_keyvault_only ? null : module.apim[0].resource_id
}

output "apim_name" {
  description = "The name of the API Management service"
  value       = var.deploy_keyvault_only ? null : module.apim[0].name
}

output "apim_gateway_url" {
  description = "The gateway URL of the API Management service"
  value       = var.deploy_keyvault_only ? null : module.apim[0].apim_gateway_url
}

output "apim_private_ip_addresses" {
  description = "The private IP addresses of the API Management service"
  value       = var.deploy_keyvault_only ? null : module.apim[0].private_ip_addresses
}

#--------------------------------------------------------------
# Application Gateway Outputs (only when deploy_keyvault_only = false)
#--------------------------------------------------------------

output "appgw_id" {
  description = "The ID of the Application Gateway"
  value       = var.deploy_keyvault_only ? null : module.appgw[0].resource_id
}

output "appgw_name" {
  description = "The name of the Application Gateway"
  value       = var.deploy_keyvault_only ? null : module.appgw[0].application_gateway_name
}

output "appgw_public_ip" {
  description = "The public IP address of the Application Gateway"
  value       = var.deploy_keyvault_only ? null : module.appgw[0].new_public_ip_address
}

output "appgw_backend_pools" {
  description = "The backend address pools configured on the Application Gateway"
  value       = var.deploy_keyvault_only ? null : module.appgw[0].backend_address_pools
}

#--------------------------------------------------------------
# WAF Policy Output (only when deploy_keyvault_only = false)
#--------------------------------------------------------------

output "waf_policy_id" {
  description = "The ID of the WAF policy"
  value       = var.deploy_keyvault_only ? null : azurerm_web_application_firewall_policy.this[0].id
}

#--------------------------------------------------------------
# Identity Outputs (always available)
#--------------------------------------------------------------

output "apim_identity_id" {
  description = "The ID of the APIM user assigned identity"
  value       = azurerm_user_assigned_identity.apim.id
}

output "appgw_identity_id" {
  description = "The ID of the Application Gateway user assigned identity"
  value       = azurerm_user_assigned_identity.appgw.id
}

#--------------------------------------------------------------
# Subnet Outputs (always available)
#--------------------------------------------------------------

output "subnet_ids" {
  description = "Map of subnet IDs by resource type (apim, appgw, private_endpoint)"
  value = {
    apim             = module.subnet["apim"].resource_id
    appgw            = module.subnet["appgw"].resource_id
    private_endpoint = module.subnet["private_endpoint"].resource_id
  }
}

output "subnet_address_prefixes" {
  description = "Map of subnet address prefixes by resource type"
  value = {
    apim             = module.subnet["apim"].address_prefixes[0]
    appgw            = module.subnet["appgw"].address_prefixes[0]
    private_endpoint = module.subnet["private_endpoint"].address_prefixes[0]
  }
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

output "apim_nsg_id" {
  description = "The ID of the API Management Network Security Group"
  value       = azurerm_network_security_group.apim.id
}

output "apim_nsg_name" {
  description = "The name of the API Management Network Security Group"
  value       = azurerm_network_security_group.apim.name
}

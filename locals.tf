locals {
  # Component naming convention: {location}-{environment}
  component_name = "${var.location}-${var.environment}"

  # Virtual network name
  virtual_network_name = "vnet-${local.component_name}"

  # Virtual network resource ID
  virtual_network_resource_id = "/subscriptions/${var.apim_subscription_id}/resourceGroups/${var.virtual_network_resource_group_name}/providers/Microsoft.Network/virtualNetworks/${local.virtual_network_name}"

  # Subnet names: snet-{az_service}-01
  apim_subnet_name  = "snet-apim-01"
  appgw_subnet_name = "snet-appgw-01"
  pe_subnet_name    = "snet-pe-01"

  # Subnet CIDR sizes by environment and resource type
  # Structure: { environment = { resource_type = cidr_size } }
  # Subnet sizes: dev = /27 (32 addresses), stage/prod = /26 (64 addresses)
  # Pass local.subnet_cidr_sizes[var.environment] directly to the IP address module
  subnet_cidr_sizes = {
    dev = {
      apim             = 27
      appgw            = 27
      private_endpoint = 27
    }
    stage = {
      apim             = 26
      appgw            = 26
      private_endpoint = 26
    }
    prod = {
      apim             = 26
      appgw            = 26
      private_endpoint = 26
    }
  }

  # Subnet configuration map for creating subnets using AVM subnet submodule
  # Maps resource type to subnet configuration
  subnet_config = {
    apim = {
      name             = local.apim_subnet_name
      address_prefixes = [module.subnet_ip_addresses.address_prefixes["apim"]]
      # APIM requires specific service delegation
      delegations = [{
        name = "apim-delegation"
        service_delegation = {
          name = "Microsoft.ApiManagement/service"
        }
      }]
      service_endpoints = [
        { service = "Microsoft.KeyVault" },
        { service = "Microsoft.Storage" },
        { service = "Microsoft.EventHub" }
      ]
      # APIM subnet needs network policies disabled for private endpoints
      private_endpoint_network_policies = "Disabled"
      # Associate the APIM NSG
      network_security_group = { id = azurerm_network_security_group.apim.id }
    }
    appgw = {
      name             = local.appgw_subnet_name
      address_prefixes = [module.subnet_ip_addresses.address_prefixes["appgw"]]
      # Application Gateway does not require delegation
      delegations       = null
      service_endpoints = null
      private_endpoint_network_policies = "Enabled"
      # Associate the Application Gateway NSG
      network_security_group = { id = azurerm_network_security_group.appgw.id }
    }
    private_endpoint = {
      name             = local.pe_subnet_name
      address_prefixes = [module.subnet_ip_addresses.address_prefixes["private_endpoint"]]
      # Private endpoints do not require delegation
      delegations       = null
      service_endpoints = null
      # Private endpoint subnet needs network policies disabled
      private_endpoint_network_policies = "Disabled"
      network_security_group            = null
    }
  }

  # Subnet resource IDs (reference created subnet modules)
  apim_subnet_id  = module.subnet["apim"].resource_id
  appgw_subnet_id = module.subnet["appgw"].resource_id
  pe_subnet_id    = module.subnet["private_endpoint"].resource_id

  # Private DNS zone resource IDs for private endpoints
  private_dns_zone_ids = {
    # APIM Private DNS Zone (for API Management private endpoints)
    apim = "/subscriptions/${var.connectivity_subscription_id}/resourceGroups/${var.dns_resource_group_name}/providers/Microsoft.Network/privateDnsZones/privatelink.azure-api.net"

    # Application Gateway Private DNS Zone (for App Gateway private endpoints)
    appgw = "/subscriptions/${var.connectivity_subscription_id}/resourceGroups/${var.dns_resource_group_name}/providers/Microsoft.Network/privateDnsZones/privatelink.appgw.azure.com"
  }

  # Key Vault certificate URI for custom domain
  keyvault_certificate_uri = "https://${local.keyvault_name}.vault.azure.net/certificates/${var.keyvault_custom_domain_certificate_name}"

  # Key Vault secret ID for SSL certificate (used by Application Gateway)
  keyvault_certificate_secret_id = "https://${local.keyvault_name}.vault.azure.net/secrets/${var.keyvault_custom_domain_certificate_name}"

  # Key Vault resource ID (references the Key Vault created in this deployment)
  keyvault_resource_id = module.keyvault.resource_id

  # Key Vault name (for consistent reference)
  keyvault_name = "kv-${local.component_name}"

  # APIM SKU mapping by environment
  apim_sku_by_environment = {
    dev   = "Developer"
    stage = "Premium"
    prod  = "Premium"
  }

  # Application Gateway autoscale capacity by environment
  appgw_autoscale_by_environment = {
    dev = {
      min_capacity = 1
      max_capacity = 4
    }
    stage = {
      min_capacity = 2
      max_capacity = 6
    }
    prod = {
      min_capacity = 2
      max_capacity = 10
    }
  }

  # Epic servers by environment
  epic_servers_by_environment = {
    dev = [
      "epic-dev-01.internal.example.com",
      "epic-dev-02.internal.example.com"
    ]
    stage = [
      "epic-stage-01.internal.example.com",
      "epic-stage-02.internal.example.com"
    ]
    prod = [
      "epic-prod-01.internal.example.com",
      "epic-prod-02.internal.example.com",
      "epic-prod-03.internal.example.com",
      "epic-prod-04.internal.example.com"
    ]
  }

  # Resource naming
  apim_name                         = "apim-${local.component_name}"
  appgw_name                        = "appgw-${local.component_name}"
  apim_user_assigned_identity_name  = "id-${local.apim_name}"
  appgw_user_assigned_identity_name = "id-${local.appgw_name}"
  waf_policy_name                   = "wafpol-${local.component_name}"
  appgw_public_ip_name              = "pip-${local.appgw_name}"
  appgw_nsg_name                    = "nsg-${local.appgw_name}"
  apim_nsg_name                     = "nsg-${local.apim_name}"

  # APIM private link FQDNs (resolve via privatelink.azure-api.net private DNS zone)
  # These FQDNs resolve directly to APIM's private IP via the private DNS zone
  apim_private_fqdn = {
    gateway          = "${local.apim_name}.privatelink.azure-api.net"
    developer_portal = "${local.apim_name}.developer.privatelink.azure-api.net"
    management       = "${local.apim_name}.management.privatelink.azure-api.net"
    scm              = "${local.apim_name}.scm.privatelink.azure-api.net"
  }
}

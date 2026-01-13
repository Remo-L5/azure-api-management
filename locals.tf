locals {
  # Component naming convention: hub-{location}
  component_name = "hub-${var.location}"

  resource_group_name = "rg-hub-${var.location}"

  # Virtual network resource ID
  virtual_network_resource_id = "/subscriptions/${var.connectivity_subscription_id}/resourceGroups/rg-hub-${var.location}/providers/Microsoft.Network/virtualNetworks/vnet-hub-${var.location}"

  # Subnet names: snet-{az_service}-{deployment_type}
  appgw_subnet_resource_id = "${local.virtual_network_resource_id}/subnets/WebServicesSubnet"

  # Private DNS zone resource IDs for private endpoints
  private_dns_zone_ids = {
    # Application Gateway Private DNS Zone (for App Gateway private endpoints)
    appgw = "/subscriptions/${var.connectivity_subscription_id}/resourceGroups/rg-hub-dns-${var.location}/providers/Microsoft.Network/privateDnsZones/privatelink.appgw.azure.com"
  }

  # Key Vault certificate URI for custom domain
  keyvault_name = "kv-ksu-conn-${var.location}-test"
  keyvault_certificate_uri = "https://${local.keyvault_name}.vault.azure.net/certificates/${var.keyvault_custom_domain_certificate_name}"

  # Key Vault secret ID for SSL certificate (used by Application Gateway)
  keyvault_certificate_secret_id = "https://${local.keyvault_name}.vault.azure.net/secrets/${var.keyvault_custom_domain_certificate_name}"

  # Resource naming
  appgw_name                        = "appgw-${local.component_name}"
  appgw_user_assigned_identity_name = "id-${local.appgw_name}"
  waf_policy_name                   = "wafpol-${local.component_name}"
  appgw_public_ip_name              = "pip-${local.appgw_name}"
  appgw_nsg_name                    = "nsg-${local.appgw_name}"

  #--------------------------------------------------------------
  # Application Gateway - Computed Values from Hosted Sites
  #--------------------------------------------------------------
  # These values are automatically generated from sites_hosted.tf
  # DO NOT MODIFY - changes should be made in sites_hosted.tf
  #--------------------------------------------------------------

  # Filter to enabled sites only
  enabled_sites = {
    for key, site in local.hosted_sites : key => site
    if site.enabled
  }

  # Get backend servers for enabled sites only
  current_backend_servers = {
    for key, servers in local.backend_servers : key => servers
    if contains(keys(local.enabled_sites), key)
  }

  #--------------------------------------------------------------
  # SSL Certificates Configuration
  #--------------------------------------------------------------

  ssl_certificates = {
    for key, site in local.enabled_sites : key => {
      name                = "${site.name}-cert"
      key_vault_secret_id = "https://${local.keyvault_name}.vault.azure.net/secrets/${site.certificate_name}"
    }
  }

  #--------------------------------------------------------------
  # Backend Address Pools Configuration
  #--------------------------------------------------------------

  backend_address_pools = {
    for key, site in local.enabled_sites : key => {
      name  = "${site.name}-backend-pool"
      fqdns = toset(lookup(local.current_backend_servers, key, []))
    }
    if length(lookup(local.current_backend_servers, key, [])) > 0
  }

  #--------------------------------------------------------------
  # Health Probe Configuration
  #--------------------------------------------------------------

  probe_configurations = {
    for key, site in local.enabled_sites : key => {
      name                                      = "${site.name}-health-probe"
      protocol                                  = site.backend_protocol
      path                                      = site.health_probe_path
      host                                      = site.custom_domain
      interval                                  = 30
      timeout                                   = 30
      unhealthy_threshold                       = 3
      pick_host_name_from_backend_http_settings = false
      match = {
        status_code = ["200-399"]
      }
    }
  }

  #--------------------------------------------------------------
  # Backend HTTP Settings Configuration
  #--------------------------------------------------------------

  backend_http_settings = {
    for key, site in local.enabled_sites : key => {
      name                                = "${site.name}-backend-settings"
      port                                = site.backend_port
      protocol                            = site.backend_protocol
      cookie_based_affinity               = site.cookie_affinity
      request_timeout                     = site.request_timeout
      probe_name                          = "${site.name}-health-probe"
      pick_host_name_from_backend_address = false
      host_name                           = site.custom_domain
    }
  }

  #--------------------------------------------------------------
  # HTTPS Listeners Configuration
  #--------------------------------------------------------------

  https_listeners = {
    for key, site in local.enabled_sites : "${key}_https" => {
      name                           = "${site.name}-https-listener"
      frontend_ip_configuration_name = "appgw-public-frontend-ip"
      frontend_port_name             = "port-443"
      protocol                       = "Https"
      ssl_certificate_name           = "${site.name}-cert"
      host_name                      = site.custom_domain
      require_sni                    = true
    }
  }

  #--------------------------------------------------------------
  # HTTP Listeners Configuration (for redirect to HTTPS)
  #--------------------------------------------------------------

  http_listeners = {
    for key, site in local.enabled_sites : "${key}_http" => {
      name                           = "${site.name}-http-listener"
      frontend_ip_configuration_name = "appgw-public-frontend-ip"
      frontend_port_name             = "port-80"
      protocol                       = "Http"
      host_name                      = site.custom_domain
    }
  }

  # Combined listeners for Application Gateway module
  all_http_listeners = merge(local.https_listeners, local.http_listeners)

  #--------------------------------------------------------------
  # Redirect Configurations (HTTP to HTTPS)
  #--------------------------------------------------------------

  redirect_configurations = {
    for key, site in local.enabled_sites : "${key}_redirect" => {
      name                 = "${site.name}-http-to-https-redirect"
      redirect_type        = "Permanent"
      target_listener_name = "${site.name}-https-listener"
      include_path         = true
      include_query_string = true
    }
  }

  #--------------------------------------------------------------
  # Request Routing Rules Configuration
  #--------------------------------------------------------------

  # HTTPS routing rules (route to backend)
  https_routing_rules = {
    for key, site in local.enabled_sites : "${key}_https_rule" => {
      name                       = "${site.name}-https-routing-rule"
      rule_type                  = "Basic"
      http_listener_name         = "${site.name}-https-listener"
      backend_address_pool_name  = "${site.name}-backend-pool"
      backend_http_settings_name = "${site.name}-backend-settings"
      priority                   = 100 + (index(keys(local.enabled_sites), key) * 10)
    }
    if contains(keys(local.backend_address_pools), key)
  }

  # HTTP redirect rules (redirect to HTTPS)
  http_redirect_rules = {
    for key, site in local.enabled_sites : "${key}_http_rule" => {
      name                        = "${site.name}-http-redirect-rule"
      rule_type                   = "Basic"
      http_listener_name          = "${site.name}-http-listener"
      redirect_configuration_name = "${site.name}-http-to-https-redirect"
      priority                    = 101 + (index(keys(local.enabled_sites), key) * 10)
    }
  }

  # Combined routing rules
  all_routing_rules = merge(local.https_routing_rules, local.http_redirect_rules)
}

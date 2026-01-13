#--------------------------------------------------------------
# Network Security Group for Application Gateway
#--------------------------------------------------------------

# NSG with required rules for Application Gateway v2
# Reference: https://learn.microsoft.com/en-us/azure/application-gateway/configuration-infrastructure#required-security-rules
resource "azurerm_network_security_group" "appgw" {
  name                = local.appgw_nsg_name
  resource_group_name = local.resource_group_name
  location            = var.location

  #--------------------------------------------------------------
  # Inbound Rules
  #--------------------------------------------------------------

  # Allow HTTPS traffic from clients (port 443)
  security_rule {
    name                       = "Allow-HTTPS-Inbound"
    priority                   = 100
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "443"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
    description                = "Allow HTTPS traffic from clients"
  }

  # Allow HTTP traffic from clients (port 80) - for redirect to HTTPS
  security_rule {
    name                       = "Allow-HTTP-Inbound"
    priority                   = 110
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "80"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
    description                = "Allow HTTP traffic from clients (redirected to HTTPS)"
  }

  # Allow Gateway Manager traffic (required for Application Gateway v2 health)
  # Ports 65200-65535 are used for backend health communication
  security_rule {
    name                       = "Allow-GatewayManager-Inbound"
    priority                   = 200
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "65200-65535"
    source_address_prefix      = "GatewayManager"
    destination_address_prefix = "*"
    description                = "Required for Application Gateway v2 infrastructure communication"
  }

  # Allow Azure Load Balancer probes (required for health probes)
  security_rule {
    name                       = "Allow-AzureLoadBalancer-Inbound"
    priority                   = 300
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "*"
    source_port_range          = "*"
    destination_port_range     = "*"
    source_address_prefix      = "AzureLoadBalancer"
    destination_address_prefix = "*"
    description                = "Required for Azure Load Balancer health probes"
  }

  # Deny all other inbound traffic
  security_rule {
    name                       = "Deny-All-Inbound"
    priority                   = 4096
    direction                  = "Inbound"
    access                     = "Deny"
    protocol                   = "*"
    source_port_range          = "*"
    destination_port_range     = "*"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
    description                = "Deny all other inbound traffic"
  }

  #--------------------------------------------------------------
  # Outbound Rules
  #--------------------------------------------------------------

  # Allow outbound traffic to the internet (required for Application Gateway)
  security_rule {
    name                       = "Allow-Internet-Outbound"
    priority                   = 100
    direction                  = "Outbound"
    access                     = "Allow"
    protocol                   = "*"
    source_port_range          = "*"
    destination_port_range     = "*"
    source_address_prefix      = "*"
    destination_address_prefix = "Internet"
    description                = "Required for Application Gateway outbound connectivity"
  }

  tags = {
    environment     = var.environment
    component       = "appgw-nsg"
  }
}

#--------------------------------------------------------------
# User Assigned Managed Identities
#--------------------------------------------------------------

# User Assigned Identity for Application Gateway (to access Key Vault)
resource "azurerm_user_assigned_identity" "appgw" {
  name                = local.appgw_user_assigned_identity_name
  resource_group_name = local.resource_group_name
  location            = var.location
}


#--------------------------------------------------------------
# WAF Policy for Application Gateway
#--------------------------------------------------------------

# Only created when not in keyvault-only mode
resource "azurerm_web_application_firewall_policy" "this" {
  name                = local.waf_policy_name
  resource_group_name = local.resource_group_name
  location            = var.location

  policy_settings {
    enabled                     = true
    mode                        = "Prevention"
    request_body_check          = true
    file_upload_limit_in_mb     = 100
    max_request_body_size_in_kb = 128
  }

  managed_rules {
    managed_rule_set {
      type    = "OWASP"
      version = "3.2"
    }

    managed_rule_set {
      type    = "Microsoft_BotManagerRuleSet"
      version = "1.0"
    }
  }

  tags = {
    environment     = var.environment
    component       = "waf"
  }
}

#--------------------------------------------------------------
# Application Gateway (using Azure Verified Module)
#--------------------------------------------------------------

# Only created when not in keyvault-only mode
module "appgw" {
  source  = "Azure/avm-res-network-applicationgateway/azurerm"
  version = "0.4.3"

  name                = local.appgw_name
  resource_group_name = local.resource_group_name
  location            = var.location

  # WAF_v2 SKU
  sku = {
    name     = "WAF_v2"
    tier     = "WAF_v2"
    capacity = 2
  }

  # Associate WAF policy
  app_gateway_waf_policy_resource_id = azurerm_web_application_firewall_policy.this[0].id

  # Gateway IP configuration (subnet)
  gateway_ip_configuration = {
    name      = "appgw-ip-config"
    subnet_id = local.appgw_subnet_resource_id
  }

  # Managed identity for Key Vault access
  managed_identities = {
    system_assigned            = false
    user_assigned_resource_ids = [azurerm_user_assigned_identity.appgw.id]
  }

  # SSL certificates from Key Vault (dynamically generated from hosted sites)
  ssl_certificates = local.ssl_certificates

  # Frontend ports
  frontend_ports = {
    http = {
      name = "port-80"
      port = 80
    }
    https = {
      name = "port-443"
      port = 443
    }
  }

  # Backend address pools (dynamically generated from hosted sites)
  backend_address_pools = local.backend_address_pools

  # Health probes (dynamically generated from hosted sites)
  probe_configurations = local.probe_configurations

  # Backend HTTP settings (dynamically generated from hosted sites)
  backend_http_settings = local.backend_http_settings

  # HTTP listeners (dynamically generated from hosted sites)
  http_listeners = local.all_http_listeners

  # Redirect configurations (dynamically generated from hosted sites)
  redirect_configuration = local.redirect_configurations

  # Request routing rules (dynamically generated from hosted sites)
  request_routing_rules = local.all_routing_rules

  # SSL policy for TLS 1.2+
  ssl_policy = {
    policy_type          = "Predefined"
    policy_name          = "AppGwSslPolicy20220101S"
    min_protocol_version = "TLSv1_2"
  }

  # Diagnostic settings
  diagnostic_settings = {
    to_law = {
      name                  = "diag-law-${var.location}"
      workspace_resource_id = var.log_analytics_resource_id
    }
  }

  # Disable telemetry
  enable_telemetry = false

  # Zone redundancy
  zones = ["1", "2", "3"]

  tags = {
    environment     = var.environment
    component       = "appgw"
  }

  depends_on = [
    azurerm_network_security_group.appgw
  ]
}

#--------------------------------------------------------------
# Autoscale Settings (stage and prod only, not in keyvault-only mode)
#--------------------------------------------------------------

# Application Gateway Autoscale Settings
# Only created for stage/prod AND when not in keyvault-only mode
resource "azurerm_monitor_autoscale_setting" "appgw" {
  count = contains(["stage", "prod"], var.environment) ? 1 : 0
  name                = "autoscale-${local.appgw_name}"
  resource_group_name = local.resource_group_name
  location            = var.location
  target_resource_id  = module.appgw[0].resource_id

  profile {
    name = "default"

    capacity {
      default = 2
      minimum = 2
      maximum = 10
    }

    # Scale out rule - CPU >= 75%, add 2 units
    rule {
      metric_trigger {
        metric_name        = "CpuUtilization"
        metric_resource_id = module.appgw[0].resource_id
        time_grain         = "PT1M"
        statistic          = "Maximum"
        time_window        = "PT10M"
        time_aggregation   = "Maximum"
        operator           = "GreaterThanOrEqual"
        threshold          = 75
      }

      scale_action {
        direction = "Increase"
        type      = "ChangeCount"
        value     = "2"
        cooldown  = "PT10M"
      }
    }

    # Scale in rule - CPU < 40%, remove 1 unit
    rule {
      metric_trigger {
        metric_name        = "CpuUtilization"
        metric_resource_id = module.appgw[0].resource_id
        time_grain         = "PT1M"
        statistic          = "Maximum"
        time_window        = "PT10M"
        time_aggregation   = "Average"
        operator           = "LessThan"
        threshold          = 40
      }

      scale_action {
        direction = "Decrease"
        type      = "ChangeCount"
        value     = "1"
        cooldown  = "PT10M"
      }
    }
  }

  tags = {
    environment     = var.environment
    component       = "appgw-autoscale"
  }
}

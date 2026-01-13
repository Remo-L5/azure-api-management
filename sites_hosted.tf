#--------------------------------------------------------------
# Hosted Sites Configuration
#--------------------------------------------------------------
# This file defines the sites hosted on the Application Gateway.
# The networking team should ONLY modify this file to add/remove sites.
#
# All other Application Gateway configuration is automatically generated
# from the definitions below. See locals.tf for the computed values.
#--------------------------------------------------------------

locals {
  #--------------------------------------------------------------
  # Hosted Sites Definition
  #--------------------------------------------------------------
  # Each site is defined with a unique key that is used consistently
  # across backend_servers, listeners, and certificates.
  #
  # IMPORTANT: The site key (e.g., "sample_web01") must match in both
  # hosted_sites AND backend_servers maps.
  #
  # Structure:
  #   {site_key} = {
  #     name                = "friendly-name"           # Used in resource naming
  #     custom_domain       = "app.example.com"         # The public-facing domain
  #     certificate_name    = "cert-name-in-keyvault"   # Key Vault certificate name
  #     health_probe_path   = "/health"                 # Health probe endpoint
  #     backend_protocol    = "Https"                   # Http or Https for backend
  #     backend_port        = 443                       # Backend server port
  #     cookie_affinity     = "Disabled"                # Enabled or Disabled
  #     request_timeout     = 30                        # Request timeout in seconds
  #     enabled             = true                      # Enable/disable the site
  #   }
  #--------------------------------------------------------------

  hosted_sites = {
    #--------------------------------------------------------------
    # Example: Same application with Dev and Prod environments
    #--------------------------------------------------------------
    # Use different keys (e.g., "myapp_dev" and "myapp_prod") to deploy
    # the same application with different configurations per environment.
    # Each gets its own listener, certificate, and backend pool.
    #--------------------------------------------------------------

    # Customer Portal - Development
    customer_portal_dev = {
      name              = "customer-portal-dev"
      custom_domain     = "dev-portal.example.com"
      certificate_name  = "dev-portal-cert"           # Can use wildcard: *.example.com
      health_probe_path = "/health"
      backend_protocol  = "Https"
      backend_port      = 443
      cookie_affinity   = "Disabled"
      request_timeout   = 30
      enabled           = true
    }

    # Customer Portal - Production
    customer_portal_prod = {
      name              = "customer-portal-prod"
      custom_domain     = "portal.example.com"
      certificate_name  = "portal-cert"               # Can use wildcard: *.example.com
      health_probe_path = "/health"
      backend_protocol  = "Https"
      backend_port      = 443
      cookie_affinity   = "Enabled"                   # Session affinity for prod
      request_timeout   = 60                          # Longer timeout for prod
      enabled           = true
    }

    #--------------------------------------------------------------
    # Example: API Gateway - Dev/Prod
    #--------------------------------------------------------------

    # API Gateway - Development
    api_gateway_dev = {
      name              = "api-dev"
      custom_domain     = "dev-api.example.com"
      certificate_name  = "dev-api-cert"
      health_probe_path = "/api/health"
      backend_protocol  = "Https"
      backend_port      = 443
      cookie_affinity   = "Disabled"
      request_timeout   = 30
      enabled           = true
    }

    # API Gateway - Production  
    api_gateway_prod = {
      name              = "api-prod"
      custom_domain     = "api.example.com"
      certificate_name  = "api-cert"
      health_probe_path = "/api/health"
      backend_protocol  = "Https"
      backend_port      = 443
      cookie_affinity   = "Disabled"
      request_timeout   = 120                         # Longer timeout for API calls
      enabled           = true
    }

    # Add more sites as needed...
  }

  #--------------------------------------------------------------
  # Backend Servers
  #--------------------------------------------------------------
  # Maps site_key -> list of backend FQDNs/IPs.
  # The keys MUST match the hosted_sites keys above.
  #
  # To add a new site:
  #   1. Add the site definition to hosted_sites above
  #   2. Add backend servers below using the same key
  #   3. Upload the SSL certificate to Key Vault
  #--------------------------------------------------------------

  backend_servers = {
    #--------------------------------------------------------------
    # Customer Portal Backends
    #--------------------------------------------------------------
    customer_portal_dev = [
      "dev-portal-vm01.internal.example.com"
    ]

    customer_portal_prod = [
      "prod-portal-vm01.internal.example.com",
      "prod-portal-vm02.internal.example.com",
      "prod-portal-vm03.internal.example.com"
    ]

    #--------------------------------------------------------------
    # API Gateway Backends
    #--------------------------------------------------------------
    api_gateway_dev = [
      "dev-api-vm01.internal.example.com"
    ]

    api_gateway_prod = [
      "prod-api-vm01.internal.example.com",
      "prod-api-vm02.internal.example.com"
    ]
  }
}

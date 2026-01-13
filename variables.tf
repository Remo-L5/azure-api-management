variable "connectivity_subscription_id" {
  description = "The subscription ID for the connectivity resources (DNS zones, etc.)"
  type        = string
}

variable "environment" {
  description = "The environment name (dev, stage, or prod)"
  type        = string

  validation {
    condition     = contains(["dev", "stage", "prod"], var.environment)
    error_message = "The environment must be one of: dev, stage, prod."
  }
}

variable "location" {
  description = "The Azure region where resources will be deployed"
  type        = string
}

variable "keyvault_custom_domain_certificate_name" {
  description = "The name of the certificate in Key Vault for custom domain"
  type        = string
}

variable "log_analytics_resource_id" {
  description = "The resource ID of the Log Analytics workspace for diagnostics"
  type        = string
}

variable "custom_domain" {
  description = "The custom domain name for APIM gateway/proxy (e.g., api.example.com)"
  type        = string
}

variable "custom_domain_developer_portal" {
  description = "The custom domain name for APIM developer portal (e.g., developer.example.com)"
  type        = string
}

variable "custom_domain_management" {
  description = "The custom domain name for APIM management endpoint (e.g., management.example.com)"
  type        = string
}

variable "custom_domain_scm" {
  description = "The custom domain name for APIM SCM/Git endpoint (e.g., scm.example.com)"
  type        = string
}

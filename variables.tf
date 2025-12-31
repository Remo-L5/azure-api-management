variable "connectivity_subscription_id" {
  description = "The subscription ID for the connectivity resources (DNS zones, etc.)"
  type        = string
}

variable "apim_subscription_id" {
  description = "The subscription ID where APIM and related resources will be deployed"
  type        = string
}

variable "tenant_id" {
  description = "The Azure Active Directory tenant ID"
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

variable "dns_resource_group_name" {
  description = "The name of the resource group containing the private DNS zones"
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

variable "virtual_network_resource_group_name" {
  description = "The name of the resource group containing the virtual network"
  type        = string
}

variable "deployment_type" {
  description = "The type of deployment - must be either 'patient' or 'business'"
  type        = string

  validation {
    condition     = contains(["patient", "business"], var.deployment_type)
    error_message = "The deployment_type must be either 'patient' or 'business'."
  }
}

variable "deploy_keyvault_only" {
  description = "When true, only deploys subnets and Key Vault to allow certificate upload before full deployment. Set to false for full infrastructure deployment."
  type        = bool
  default     = false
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

variable "apim_resource_group_name" {
  description = "The name of the resource group for APIM and Application Gateway resources"
  type        = string
}

variable "publisher_email" {
  description = "The email address of the APIM publisher"
  type        = string
}

variable "publisher_name" {
  description = "The name of the APIM publisher"
  type        = string
}



variable "virtual_network_address_space" {
  description = "The address space of the virtual network in CIDR notation (e.g., 10.0.0.0/22). Used to calculate subnet address prefixes."
  type        = string

  validation {
    condition     = can(cidrhost(var.virtual_network_address_space, 0))
    error_message = "The virtual_network_address_space must be a valid CIDR notation (e.g., 10.0.0.0/22)."
  }
}

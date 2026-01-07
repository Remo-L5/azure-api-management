# Azure API Management Infrastructure

Terraform infrastructure for deploying Azure API Management (APIM) in Internal VNet mode with Application Gateway WAF v2 as the public-facing entry point.

## Architecture Overview

```
                                    ┌─────────────────────────────────────────────────────────────────┐
                                    │                         Azure VNet                              │
                                    │                                                                 │
    ┌──────────┐                    │  ┌─────────────────────┐      ┌─────────────────────────────┐   │
    │          │    HTTPS (443)     │  │  Application        │      │  API Management             │   │
    │  Client  │───────────────────►│  │  Gateway WAF v2     │─────►│  (Internal VNet Mode)       │   │
    │          │                    │  │                     │      │                             │   │
    └──────────┘                    │  │  • WAF Policy       │      │  • Gateway/Proxy            │   │
                                    │  │  • SSL Termination  │      │  • Developer Portal         │   │
                                    │  │  • URL Routing      │      │  • Management API           │   │
                                    │  │  • Health Probes    │      │  • SCM/Git                  │   │
                                    │  │                     │      │                             │   │
                                    │  └─────────────────────┘      └─────────────────────────────┘   │
                                    │           │                              ▲                      │
                                    │           │                              │                      │
                                    │           │    ┌─────────────────────────┘                      │
                                    │           │    │  Private Endpoint                              │
                                    │           ▼    │                                                │
                                    │  ┌─────────────────────┐                                        │
                                    │  │  Epic Servers       │  (Initial deployment routes here)      │
                                    │  │  Backend Pool       │                                        │
                                    │  └─────────────────────┘                                        │
                                    │                                                                 │
                                    └─────────────────────────────────────────────────────────────────┘
```

## Features

- **Two-Phase Deployment**: Deploy Key Vault first to upload certificates, then deploy full infrastructure
- **Private APIM Deployment**: API Management deployed in Internal VNet mode, accessible only via private endpoint
- **WAF Protection**: Application Gateway with WAF v2 using OWASP 3.2 and Microsoft Bot Manager rule sets
- **Multi-Domain Support**: Separate custom domains for gateway, developer portal, management, and SCM endpoints
- **SSL/TLS Termination**: Centralized certificate management via Azure Key Vault (provisioned by this module)
- **Autoscaling**: Automatic scaling for stage and production environments based on CPU utilization
- **Zero-Downtime Migration**: Initial deployment routes to existing backend (epic-servers) with easy cutover to APIM
- **Infrastructure as Code**: Fully automated deployment using Terraform and Azure Verified Modules

## Azure Verified Modules Used

This project uses the following [Azure Verified Modules (AVM)](https://azure.github.io/Azure-Verified-Modules/):

| Module | Version | Purpose |
|--------|---------|---------|
| [avm-res-keyvault-vault](https://github.com/Azure/terraform-azurerm-avm-res-keyvault-vault) | 0.10.0 | Key Vault for certificate storage |
| [avm-res-apimanagement-service](https://github.com/Azure/terraform-azurerm-avm-res-apimanagement-service) | 0.0.5 | API Management service |
| [avm-res-network-applicationgateway](https://github.com/Azure/terraform-azurerm-avm-res-network-applicationgateway) | 0.4.3 | Application Gateway WAF v2 |
| [avm-res-network-virtualnetwork//subnet](https://github.com/Azure/terraform-azurerm-avm-res-network-virtualnetwork) | 0.16.0 | Subnet provisioning |
| [avm-utl-network-ip-addresses](https://github.com/Azure/terraform-azurerm-avm-utl-network-ip-addresses) | 0.1.0 | IP address calculation |

## Prerequisites

- [Terraform](https://www.terraform.io/downloads) >= 1.12.0
- [Azure CLI](https://docs.microsoft.com/en-us/cli/azure/install-azure-cli) >= 2.50.0
- Azure subscriptions with appropriate permissions:
  - **APIM Subscription**: Contributor + User Access Administrator (for RBAC assignments)
  - **Connectivity Subscription**: Reader access to private DNS zones
- Existing resources:
  - Virtual Network with available address space
  - Log Analytics workspace
  - Private DNS zones for `privatelink.azure-api.net`
- SSL certificate (PFX format) for custom domains (wildcard or SAN certificate)

## File Structure

```
azure-api-management/
├── main.tf                    # Main infrastructure resources
├── variables.tf               # Input variable definitions
├── locals.tf                  # Local values and computed variables
├── outputs.tf                 # Output definitions
├── terraform.tf               # Provider configuration
├── terraform.tfvars.sample    # Sample variable values
└── README.md                  # This file
```

## Resources Created

| Resource | Phase | Description |
|----------|-------|-------------|
| **Key Vault** | 1 | Stores SSL certificates for custom domains |
| **Subnets** | 1 | Dedicated subnets for APIM, AppGW, and private endpoints |
| **Network Security Groups** | 1 | Security rules for AppGW and APIM subnets |
| **API Management** | 2 | Internal VNet mode instance with private endpoint |
| **Application Gateway** | 2 | WAF v2 with public IP for external access |
| **WAF Policy** | 2 | OWASP 3.2 + Bot Manager protection |
| **User Assigned Identities** | 2 | Separate identities for APIM and AppGW |
| **Role Assignments** | 2 | Key Vault access for certificate retrieval |
| **Autoscale Settings** | 2 | CPU-based scaling (stage/prod only) |

## Configuration

### Input Variables

| Variable | Description | Example |
|----------|-------------|---------|
| `deploy_keyvault_only` | Phase 1 deployment flag | `true` / `false` |
| `connectivity_subscription_id` | Subscription with DNS zones | `00000000-...` |
| `apim_subscription_id` | Subscription for APIM deployment | `00000000-...` |
| `environment` | Environment name | `dev`, `stage`, `prod` |
| `location` | Azure region | `eastus2` |
| `deployment_type` | Deployment classification | `patient`, `business` |
| `custom_domain` | Gateway/proxy domain | `api.example.com` |
| `custom_domain_developer_portal` | Developer portal domain | `developer.example.com` |
| `custom_domain_management` | Management API domain | `management.example.com` |
| `custom_domain_scm` | SCM/Git domain | `scm.example.com` |
| `publisher_email` | APIM publisher email | `admin@example.com` |
| `publisher_name` | APIM publisher name | `Example Org` |
| `virtual_network_address_space` | VNet CIDR | `10.100.0.0/22` |

### Environment Differences

| Setting | Dev | Stage | Prod |
|---------|-----|-------|------|
| APIM SKU | Developer | Premium | Premium |
| APIM Capacity | 1 | 1-3 | 1-3 |
| AppGW Capacity | 1 | 1-10 | 1-10 |
| Subnet Size | /27 | /26 | /26 |
| Autoscaling | No | Yes | Yes |
| KV Purge Protection | No | No | Yes |

## Deployment

This module uses a **two-phase deployment** approach to handle the certificate dependency.

### Phase 1: Deploy Key Vault and Subnets

First, deploy only the Key Vault and network infrastructure so you can upload the SSL certificate.

```bash
# Clone the repository
git clone https://github.com/your-org/azure-api-management.git
cd azure-api-management

# Copy and configure variables
cp terraform.tfvars.sample terraform.tfvars

# Edit terraform.tfvars - set deploy_keyvault_only = true
```

```bash
# Login to Azure
az login
az account set --subscription "<apim_subscription_id>"

# Initialize and deploy Phase 1
terraform init
terraform plan -out=tfplan
terraform apply tfplan
```

### Phase 1.5: Upload SSL Certificate

After Phase 1 completes, upload your SSL certificate to the Key Vault:

```bash
# Get the Key Vault name from outputs
terraform output keyvault_name

# Upload the certificate (PFX format)
az keyvault certificate import \
  --vault-name "<keyvault-name>" \
  --name "<certificate-name-from-tfvars>" \
  --file "/path/to/certificate.pfx" \
  --password "<pfx-password>"
```

### Phase 2: Deploy Full Infrastructure

Once the certificate is uploaded, deploy the remaining infrastructure:

```bash
# Edit terraform.tfvars - set deploy_keyvault_only = false
```

```bash
# Plan and apply Phase 2
terraform plan -out=tfplan
terraform apply tfplan
```

### Post-Deployment: DNS Configuration

After deployment, create DNS records pointing your custom domains to the Application Gateway public IP:

```bash
# Get the Application Gateway public IP
terraform output appgw_public_ip

# Create A records for each custom domain:
# - api.example.com          -> <AppGW Public IP>
# - developer.example.com    -> <AppGW Public IP>
# - management.example.com   -> <AppGW Public IP>
# - scm.example.com          -> <AppGW Public IP>
```

## Migration Workflow

This infrastructure supports a zero-downtime migration pattern from existing backends to APIM.

### Initial Deployment (Epic Servers)

By default, the gateway domain (`api.example.com`) routes to the `epic-servers` backend pool. This allows you to:

1. Deploy the infrastructure without impacting existing traffic
2. Test the Application Gateway and WAF configuration
3. Validate SSL/TLS termination and routing

### Cutover to APIM

When ready to route traffic through APIM:

1. **Edit `main.tf`** - In the Application Gateway module configuration:
   - Comment out the `rule-gateway-to-epic` routing rule
   - Uncomment the `rule-gateway-to-apim` routing rule

2. **Apply changes**:
   ```bash
   terraform plan -out=tfplan
   terraform apply tfplan
   ```

3. **Verify** - Test the gateway endpoint to confirm traffic flows through APIM

### Rollback

To rollback to epic-servers:
1. Reverse the routing rule changes in `main.tf`
2. Apply the configuration

## Network Security

### Application Gateway NSG Rules

| Direction | Priority | Name | Port | Source | Purpose |
|-----------|----------|------|------|--------|---------|
| Inbound | 100 | AllowHTTPS | 443 | Internet | Client traffic |
| Inbound | 110 | AllowHTTP | 80 | Internet | HTTP redirect |
| Inbound | 200 | AllowGatewayManager | 65200-65535 | GatewayManager | Health probes |
| Inbound | 210 | AllowAzureLoadBalancer | Any | AzureLoadBalancer | LB health |
| Inbound | 4096 | DenyAllInbound | Any | Any | Default deny |
| Outbound | 100 | AllowAllOutbound | Any | Any | Backend communication |

### APIM NSG Rules (Internal VNet Mode)

| Direction | Priority | Name | Port | Source | Purpose |
|-----------|----------|------|------|--------|---------|
| Inbound | 100 | AllowAppGateway | 443, 3443 | AppGW Subnet | Gateway traffic |
| Inbound | 110 | AllowManagement | 3443 | ApiManagement | Management plane |
| Inbound | 120 | AllowLoadBalancer | 6390 | AzureLoadBalancer | Health monitoring |
| Inbound | 4096 | DenyAllInbound | Any | Any | Default deny |
| Outbound | 100-180 | Various | Various | Various | Azure services |
| Outbound | 4096 | DenyAllOutbound | Any | Any | Default deny |

## Outputs

| Output | Description |
|--------|-------------|
| `apim_id` | API Management resource ID |
| `apim_name` | API Management instance name |
| `apim_gateway_url` | APIM gateway URL |
| `apim_private_ip_addresses` | Private IP addresses for APIM |
| `appgw_id` | Application Gateway resource ID |
| `appgw_name` | Application Gateway name |
| `appgw_public_ip` | Application Gateway public IP address |
| `subnet_ids` | Map of created subnet IDs |
| `appgw_nsg_id` | Application Gateway NSG ID |
| `apim_nsg_id` | API Management NSG ID |

## Troubleshooting

### Common Issues

#### 1. Certificate Access Errors

**Symptom**: APIM or AppGW fails to retrieve certificate from Key Vault

**Solution**: Verify the managed identities have the correct RBAC roles:
- `Key Vault Secrets User` - For reading certificate secrets
- `Key Vault Certificate User` - For reading certificate metadata

```bash
# Check role assignments
az role assignment list --scope "/subscriptions/.../resourceGroups/.../providers/Microsoft.KeyVault/vaults/<keyvault-name>"
```

#### 2. Health Probe Failures

**Symptom**: Application Gateway backend health shows unhealthy

**Solution**:
1. Verify NSG rules allow traffic from AppGW subnet to APIM subnet
2. Check APIM is responding on the probe path (`/status-0123456789abcdef`)
3. Verify the host header in probe configuration matches the custom domain

#### 3. 502 Bad Gateway Errors

**Symptom**: Clients receive 502 errors when accessing the API

**Solution**:
1. Check APIM backend pool is using the correct FQDN
2. Verify private DNS resolution for `*.privatelink.azure-api.net`
3. Confirm the backend HTTP setting has the correct `host_name` configured

#### 4. APIM Developer Portal Not Loading

**Symptom**: Developer portal shows blank page or errors

**Solution**:
1. Ensure CORS is configured in APIM for the developer portal domain
2. Verify the developer portal custom domain is correctly configured
3. Check the portal has been published after APIM deployment

### Useful Commands

```bash
# View Terraform state
terraform state list

# Check specific resource
terraform state show 'module.apim.azurerm_api_management.this'

# Refresh state from Azure
terraform refresh

# View outputs
terraform output

# Destroy specific resource (use with caution)
terraform destroy -target='module.apim'
```

## Security Considerations

1. **Network Isolation**: APIM is deployed in Internal VNet mode with no public endpoint
2. **WAF Protection**: All traffic passes through WAF with OWASP 3.2 rules enabled
3. **TLS Enforcement**: HTTP traffic is automatically redirected to HTTPS
4. **Key Vault Integration**: Certificates are stored securely in Key Vault with RBAC access
5. **NSG Rules**: Restrictive security groups limit traffic to required ports only
6. **Managed Identities**: User-assigned identities avoid credential management

## Contributing

1. Create a feature branch
2. Make your changes
3. Run `terraform fmt` and `terraform validate`
4. Submit a pull request

## License

See [LICENSE](LICENSE) for details.
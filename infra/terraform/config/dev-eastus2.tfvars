# Deployment target: dev in eastus2. The file name must be
# <environment>-<region>.tfvars (see infra/terraform/README.md).
environment = "dev"
region      = "eastus2"
instance    = "001"
tags        = {}

virtual_network = {
  address_space            = "10.21.0.0/16"
  container_apps_subnet    = "10.21.16.0/23"
  functions_subnet         = "10.21.2.0/24"
  private_endpoints_subnet = "10.21.3.0/24"
}

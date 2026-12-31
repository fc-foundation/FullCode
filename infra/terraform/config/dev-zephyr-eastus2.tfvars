# Deployment target: dev in eastus2, in the ZephyrWebbedDevelopment subscription.
# The file name must be <environment>-<subscription_alias>-<region>.tfvars (see
# infra/terraform/README.md).
environment        = "dev"
subscription_alias = "zephyr"
region             = "eastus2"
workload           = "fc"
instance           = "001"
tags               = {}

virtual_network = {
  address_space            = "10.20.0.0/16"
  container_apps_subnet    = "10.20.16.0/23"
  functions_subnet         = "10.20.2.0/24"
  private_endpoints_subnet = "10.20.3.0/24"
}

# Deployment target: dev in eastus2, in the ZephyrWebbedDevelopment subscription.
# The file name must be <environment>-<subscription_alias>-<region>.tfvars (see
# infra/terraform/README.md).
environment        = "dev"
subscription_alias = "zephyr"
region             = "eastus2"
workload           = "zw"
instance           = "001"
tags               = {}

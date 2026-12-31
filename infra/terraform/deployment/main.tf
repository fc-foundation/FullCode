locals {
  tags = merge(var.tags, {
    environment = var.environment
    region      = var.region
    workload    = var.workload
    managed_by  = "terraform"
  })
}

# The target's main resource group: holds all future workload resources for
# this environment and region.
module "main_resource_group" {
  source = "../modules/resource-group"

  environment = var.environment
  region      = var.region
  instance    = var.instance
  workload    = var.workload

  tags = local.tags
}

# Only for targets whose config file sets virtual_network.
module "virtual_network" {
  source = "../modules/virtual-network"
  count  = var.virtual_network == null ? 0 : 1

  environment         = var.environment
  region              = var.region
  instance            = var.instance
  workload            = var.workload
  resource_group_name = module.main_resource_group.name

  address_space            = var.virtual_network.address_space
  container_apps_subnet    = var.virtual_network.container_apps_subnet
  functions_subnet         = var.virtual_network.functions_subnet
  private_endpoints_subnet = var.virtual_network.private_endpoints_subnet

  tags = local.tags
}

# The target's main resource group: holds all future workload resources for
# this environment and region.
module "main_resource_group" {
  source = "../modules/resource-group"

  environment = var.environment
  region      = var.region
  instance    = var.instance
  workload    = var.workload

  tags = merge(var.tags, {
    environment = var.environment
    region      = var.region
    workload    = var.workload
    managed_by  = "terraform"
  })
}

output "main_resource_group_name" {
  value = module.main_resource_group.name
}

output "main_resource_group_id" {
  value = module.main_resource_group.id
}

output "main_resource_group_location" {
  value = module.main_resource_group.location
}

# The network outputs are null when the target has no virtual network.
output "virtual_network_id" {
  value = one(module.virtual_network[*].id)
}

output "container_apps_subnet_id" {
  value = one(module.virtual_network[*].container_apps_subnet_id)
}

output "functions_subnet_id" {
  value = one(module.virtual_network[*].functions_subnet_id)
}

output "private_endpoints_subnet_id" {
  value = one(module.virtual_network[*].private_endpoints_subnet_id)
}

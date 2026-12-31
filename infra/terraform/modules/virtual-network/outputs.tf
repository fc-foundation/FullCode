output "id" {
  value = azurerm_virtual_network.this.id
}

output "container_apps_subnet_id" {
  value = azurerm_subnet.this["container_apps"].id
}

output "functions_subnet_id" {
  value = azurerm_subnet.this["functions"].id
}

output "private_endpoints_subnet_id" {
  value = azurerm_subnet.this["private_endpoints"].id
}

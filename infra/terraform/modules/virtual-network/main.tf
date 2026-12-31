# One virtual network with a subnet for each purpose, and an NSG for each subnet.
# See docs/specs/infra/007-virtual-network.
#
# Address plan, relative to a /16 address space 10.x.0.0/16. The reserved ranges
# match the target architecture (docs/diagrams/isolated-network.pdf); don't use
# them for anything else.
#   10.x.1.0/24   reserved: Application Gateway
#   10.x.2.0/24   functions
#   10.x.3.0/24   private endpoints
#   10.x.4.0/24   reserved: Azure Firewall
#   10.x.16.0/23  container apps

locals {
  # Instance numbers are part of deployed names, so never renumber them.
  # Container Apps and Flex Consumption Functions use the same delegation, but
  # Azure doesn't let them share a subnet.
  subnets = {
    container_apps = {
      instance   = "001"
      purpose    = "ContainerApps"
      cidr       = var.container_apps_subnet
      delegation = "Microsoft.App/environments"
    }
    functions = {
      instance   = "002"
      purpose    = "Functions"
      cidr       = var.functions_subnet
      delegation = "Microsoft.App/environments"
    }
    private_endpoints = {
      instance   = "003"
      purpose    = "PrivateEndpoints"
      cidr       = var.private_endpoints_subnet
      delegation = null
    }
  }
}

module "virtual_network_naming" {
  source = "../naming"

  resource_type = "virtual_network"
  environment   = var.environment
  region        = var.region
  instance      = var.instance
  workload      = var.workload
}

module "subnet_naming" {
  source   = "../naming"
  for_each = local.subnets

  resource_type = "subnet"
  environment   = var.environment
  region        = var.region
  instance      = each.value.instance
  workload      = var.workload
}

module "network_security_group_naming" {
  source   = "../naming"
  for_each = local.subnets

  resource_type = "network_security_group"
  environment   = var.environment
  region        = var.region
  instance      = each.value.instance
  workload      = var.workload
}

resource "azurerm_virtual_network" "this" {
  name                = module.virtual_network_naming.name
  location            = var.region
  resource_group_name = var.resource_group_name
  address_space       = [var.address_space]
  tags                = var.tags

  lifecycle {
    prevent_destroy = true
  }
}

resource "azurerm_subnet" "this" {
  for_each = local.subnets

  name                 = module.subnet_naming[each.key].name
  resource_group_name  = var.resource_group_name
  virtual_network_name = azurerm_virtual_network.this.name
  address_prefixes     = [each.value.cidr]

  # Makes NSG rules apply to private endpoints in the subnet.
  private_endpoint_network_policies = "Enabled"

  # Private endpoints only receive traffic, so their subnet needs no way out.
  default_outbound_access_enabled = each.key != "private_endpoints"

  dynamic "delegation" {
    for_each = each.value.delegation == null ? [] : [each.value.delegation]

    content {
      name = each.value.purpose

      service_delegation {
        name    = delegation.value
        actions = ["Microsoft.Network/virtualNetworks/subnets/join/action"]
      }
    }
  }

  lifecycle {
    prevent_destroy = true
  }
}

# No custom rules yet: Azure's default rules block inbound internet traffic.
resource "azurerm_network_security_group" "this" {
  for_each = local.subnets

  name                = module.network_security_group_naming[each.key].name
  location            = var.region
  resource_group_name = var.resource_group_name

  # Azure doesn't support tags on subnets, so the NSG says what its subnet is for.
  tags = merge(var.tags, { Purpose = each.value.purpose })

  lifecycle {
    prevent_destroy = true
  }
}

resource "azurerm_subnet_network_security_group_association" "this" {
  for_each = local.subnets

  subnet_id                 = azurerm_subnet.this[each.key].id
  network_security_group_id = azurerm_network_security_group.this[each.key].id

  lifecycle {
    prevent_destroy = true
  }
}

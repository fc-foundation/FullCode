variable "environment" {
  description = "Deployment environment (dev, test, prod)."
  type        = string
}

variable "region" {
  description = "Full Azure region name, e.g. \"eastus2\"."
  type        = string
}

variable "instance" {
  description = "Zero-padded instance number of the virtual network, e.g. \"001\". Subnets and NSGs have their own fixed numbers."
  type        = string
  default     = "001"
}

variable "workload" {
  description = "Workload token used in names, e.g. \"fc\". Validated by modules/naming."
  type        = string
  default     = "fc"
}

variable "resource_group_name" {
  description = "Name of the existing resource group to create the network in."
  type        = string
}

# cidrsubnet(x, 0, 0) returns the range starting at its network address, so the
# comparisons below reject invalid CIDR and ranges such as
# 10.20.2.5/24, which Azure would only reject during apply.

variable "address_space" {
  description = "Address space of the virtual network. Must not overlap with any network it will be connected to."
  type        = string

  validation {
    condition     = can(cidrnetmask(var.address_space)) && try(cidrsubnet(var.address_space, 0, 0) == var.address_space, false)
    error_message = "address_space must be an IPv4 CIDR range that starts at its network address, e.g. \"10.20.0.0/16\"."
  }
}

variable "container_apps_subnet" {
  description = "Address range of the Container Apps environment's subnet. Can't be changed once an environment uses it."
  type        = string

  validation {
    condition     = can(cidrnetmask(var.container_apps_subnet)) && try(cidrsubnet(var.container_apps_subnet, 0, 0) == var.container_apps_subnet, false)
    error_message = "container_apps_subnet must be an IPv4 CIDR range that starts at its network address, e.g. \"10.20.16.0/23\"."
  }

  validation {
    condition     = try(tonumber(split("/", var.container_apps_subnet)[1]) <= 27, true)
    error_message = "container_apps_subnet must be /27 or larger, the smallest size Azure allows for a Container Apps environment."
  }
}

variable "functions_subnet" {
  description = "Address range of the subnet for outbound traffic from Flex Consumption Functions."
  type        = string

  validation {
    condition     = can(cidrnetmask(var.functions_subnet)) && try(cidrsubnet(var.functions_subnet, 0, 0) == var.functions_subnet, false)
    error_message = "functions_subnet must be an IPv4 CIDR range that starts at its network address, e.g. \"10.20.2.0/24\"."
  }

  validation {
    condition     = try(tonumber(split("/", var.functions_subnet)[1]) <= 27, true)
    error_message = "functions_subnet must be /27 or larger, the smallest size Azure allows for Flex Consumption Functions."
  }
}

variable "private_endpoints_subnet" {
  description = "Address range of the private endpoints' subnet."
  type        = string

  validation {
    condition     = can(cidrnetmask(var.private_endpoints_subnet)) && try(cidrsubnet(var.private_endpoints_subnet, 0, 0) == var.private_endpoints_subnet, false)
    error_message = "private_endpoints_subnet must be an IPv4 CIDR range that starts at its network address, e.g. \"10.20.3.0/24\"."
  }
}

variable "tags" {
  description = "Tags to apply to the virtual network and NSGs. NSGs also get a purpose tag."
  type        = map(string)
  default     = {}
}

# Values come from ../config/<environment>[-<subscription_alias>]-<region>.tfvars. environment, region,
# instance and workload are validated by modules/naming, which owns the allowed
# values.

variable "environment" {
  description = "Deployment environment: dev, test, or prod."
  type        = string
}

variable "region" {
  description = "Full Azure region name, e.g. \"eastus2\". Must be a key in region_abbreviations in modules/naming/locals.tf."
  type        = string
}

variable "instance" {
  description = "Zero-padded 3-digit instance number of the main resource group, e.g. \"001\"."
  type        = string
}

variable "workload" {
  description = "Workload token used in resource names and the workload tag: \"fc\" (FullCode) or \"zw\" (ZephyrWebbed)."
  type        = string
  default     = "fc"
}

# Not used by any resource: it's part of the target's name, which selects the
# GitHub Environment (and so the subscription) and the state key. Declared here
# so that config files can set it. See docs/specs/infra/006-multi-subscription-targets.
variable "subscription_alias" {
  description = "Short name of the target's subscription, e.g. \"zephyr\". Omit for the environment's default subscription."
  type        = string
  default     = null

  validation {
    condition     = var.subscription_alias == null || can(regex("^[a-z0-9]+$", var.subscription_alias))
    error_message = "subscription_alias must be lowercase alphanumeric, e.g. \"zephyr\"."
  }
}

# The ranges are validated by modules/virtual-network.
variable "virtual_network" {
  description = "Address ranges (CIDR) of the target's virtual network and its subnets. Omit for no network."
  type = object({
    address_space            = string
    container_apps_subnet    = string
    functions_subnet         = string
    private_endpoints_subnet = string
  })
  default = null
}

variable "tags" {
  description = "Extra tags for this target, added to the ones the root always sets."
  type        = map(string)
  default     = {}

  # Azure tag names are case-insensitive, so "Environment" would collide with
  # the root's "environment" even though merge() treats them as different keys.
  validation {
    condition     = length(setintersection([for name in keys(var.tags) : lower(name)], ["environment", "region", "workload", "managed_by"])) == 0
    error_message = "tags can't set environment, region, workload, or managed_by (in any letter case): the root sets those."
  }
}

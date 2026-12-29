# Values come from ../config/<environment>-<region>.tfvars. environment, region,
# and instance are validated by modules/naming, which owns the allowed values.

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

output "enterprise_boundaries" {
  description = "Enterprise-wide address allocation boundaries."
  value       = local.enterprise_boundaries
}

output "accounts" {
  description = "Account, environment, ownership and lifecycle catalogue."
  value       = local.accounts
}

output "vpcs" {
  description = "VPC allocations and metadata."
  value       = local.vpcs
}

output "subnets" {
  description = "Subnet allocations organized by account, region, VPC, AZ and purpose."
  value       = local.subnets
}

output "external_networks" {
  description = "Externally managed or connected networks."
  value       = local.external_networks
}

output "reserved_ranges" {
  description = "Approved ranges reserved for future infrastructure."
  value       = local.reserved_ranges
}

output "available_ranges" {
  description = "Ranges confirmed available after enterprise-wide inventory."
  value       = local.available_ranges
}

output "status_definitions" {
  description = "Meaning of registry allocation lifecycle statuses."
  value       = local.status_definitions
}

output "allocation_statuses" {
  description = "All allocation status values represented in the registry."
  value       = toset([for status in ["deployed", "configured", "reserved", "proposed", "available"] : status])
}

output "validation_errors" {
  description = "CIDR duplicates, overlaps, containment failures and external conflicts."
  value       = local.validation_errors
}

output "is_valid" {
  description = "Whether the registry passed overlap and containment validation."
  value       = length(local.validation_errors) == 0

  precondition {
    condition     = length(local.validation_errors) == 0
    error_message = "CIDR registry validation failed: ${join("; ", local.validation_errors)}"
  }
}

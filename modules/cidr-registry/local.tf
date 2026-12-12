locals {
  enterprise_boundaries = {
    private_ipv4 = {
      cidr        = "10.0.0.0/8"
      purpose     = "Enterprise private IPv4 allocation boundary"
      status      = "configured"
      owner       = "Enterprise Network"
      region      = "global"
      environment = "all"
      approval    = "Repository planning boundary; live-space approval not verified"
    }
  }

  accounts = {
    management = {
      name        = "Management"
      environment = "management"
      purpose     = "AWS Organizations and landing-zone management"
      status      = "configured"
      region      = "global"
      account_id  = null
      lifecycle   = "active"
    }
    log_archive = {
      name        = "Log Archive"
      environment = "log-archive"
      purpose     = "Centralized log retention"
      status      = "configured"
      region      = "global"
      account_id  = null
      lifecycle   = "active"
    }
    security = {
      name        = "Security"
      environment = "security"
      purpose     = "Security tooling and controls"
      status      = "configured"
      region      = "global"
      account_id  = null
      lifecycle   = "active"
    }
    networking = {
      name        = "Networking"
      environment = "network"
      purpose     = "Transit Gateway and network inspection"
      status      = "configured"
      region      = "global"
      account_id  = null
      lifecycle   = "active"
    }
    shared_services = {
      name        = "Shared Services"
      environment = "shared-services"
      purpose     = "Directory, DNS, and shared infrastructure"
      status      = "configured"
      region      = "global"
      account_id  = null
      lifecycle   = "active"
    }
    production = {
      name        = "Production"
      environment = "production"
      purpose     = "Production workloads"
      status      = "configured"
      region      = "global"
      account_id  = null
      lifecycle   = "active"
    }
    staging = {
      name        = "Staging"
      environment = "staging"
      purpose     = "Pre-production workloads"
      status      = "configured"
      region      = "global"
      account_id  = null
      lifecycle   = "active"
    }
    development = {
      name        = "Development"
      environment = "development"
      purpose     = "Development workloads"
      status      = "configured"
      region      = "global"
      account_id  = null
      lifecycle   = "active"
    }
    sandbox = {
      name        = "Sandbox"
      environment = "sandbox"
      purpose     = "Isolated experimentation"
      status      = "configured"
      region      = "global"
      account_id  = null
      lifecycle   = "active"
    }
  }

  vpcs = {
    networking_inspection = {
      account     = "networking"
      name        = "inspection"
      cidr        = null
      status      = "proposed"
      purpose     = "Transit Gateway inspection and Network Firewall"
      region      = "not-recorded"
      environment = "network"
      approval    = "No approved inspection VPC CIDR is recorded"
      source      = "environments/network/terraform.tfvars.example"
      lifecycle   = "planned"
    }
    shared_services_main = {
      account     = "shared_services"
      name        = "shared_services"
      cidr        = "10.40.0.0/16"
      status      = "configured"
      purpose     = "Shared Services and AWS Managed AD"
      region      = "not-recorded"
      environment = "shared-services"
      approval    = "Repository default; deployment and approval unverified"
      source      = "environments/shared-services/variables.tf"
      lifecycle   = "existing-or-proposed"
    }
    production_main = {
      account     = "production"
      name        = "production"
      cidr        = "10.50.0.0/16"
      status      = "configured"
      purpose     = "Production application and database workloads"
      region      = "not-recorded"
      environment = "production"
      approval    = "Repository constant; deployment and approval unverified"
      source      = "modules/workloads/prod/main.tf"
      lifecycle   = "existing-or-proposed"
    }
    staging_main = {
      account     = "staging"
      name        = "stage"
      cidr        = "10.60.0.0/16"
      status      = "configured"
      purpose     = "Staging application workloads"
      region      = "not-recorded"
      environment = "staging"
      approval    = "Repository constant; deployment and approval unverified"
      source      = "modules/workloads/stage/main.tf"
      lifecycle   = "existing-or-proposed"
    }
    development_main = {
      account     = "development"
      name        = "dev"
      cidr        = "10.70.0.0/16"
      status      = "configured"
      purpose     = "Development application workloads"
      region      = "not-recorded"
      environment = "development"
      approval    = "Repository default; deployment and approval unverified"
      source      = "environments/workload-dev/variables.tf"
      lifecycle   = "existing-or-proposed"
    }
    sandbox_main = {
      account     = "sandbox"
      name        = "sandbox"
      cidr        = "10.80.0.0/16"
      status      = "configured"
      purpose     = "Sandbox application workloads"
      region      = "not-recorded"
      environment = "sandbox"
      approval    = "Repository default; deployment and approval unverified"
      source      = "environments/sandbox/variables.tf"
      lifecycle   = "existing-or-proposed"
    }
  }

  subnets = {
    shared_services_app_az1 = {
      account = "shared_services", environment = "shared-services", region = "not-recorded",
      vpc     = "shared_services", az_name = "AZ-1", az_id = null, purpose = "private",
      cidr    = "10.40.10.0/24", status = "configured", lifecycle = "existing-or-proposed"
    }
    shared_services_app_az2 = {
      account = "shared_services", environment = "shared-services", region = "not-recorded",
      vpc     = "shared_services", az_name = "AZ-2", az_id = null, purpose = "private",
      cidr    = "10.40.11.0/24", status = "configured", lifecycle = "existing-or-proposed"
    }
    shared_services_app_az3 = {
      account = "shared_services", environment = "shared-services", region = "not-recorded",
      vpc     = "shared_services", az_name = "AZ-3", az_id = null, purpose = "private",
      cidr    = "10.40.12.0/24", status = "configured", lifecycle = "existing-or-proposed"
    }
    production_app_az1 = {
      account = "production", environment = "production", region = "not-recorded",
      vpc     = "production", az_name = "AZ-1", az_id = null, purpose = "private_application",
      cidr    = "10.50.10.0/24", status = "configured", lifecycle = "existing-or-proposed"
    }
    production_app_az2 = {
      account = "production", environment = "production", region = "not-recorded",
      vpc     = "production", az_name = "AZ-2", az_id = null, purpose = "private_application",
      cidr    = "10.50.11.0/24", status = "configured", lifecycle = "existing-or-proposed"
    }
    production_app_az3 = {
      account = "production", environment = "production", region = "not-recorded",
      vpc     = "production", az_name = "AZ-3", az_id = null, purpose = "private_application",
      cidr    = "10.50.12.0/24", status = "configured", lifecycle = "existing-or-proposed"
    }
    production_db_az1 = {
      account = "production", environment = "production", region = "not-recorded",
      vpc     = "production", az_name = "AZ-1", az_id = null, purpose = "private_database",
      cidr    = "10.50.20.0/24", status = "configured", lifecycle = "existing-or-proposed"
    }
    production_db_az2 = {
      account = "production", environment = "production", region = "not-recorded",
      vpc     = "production", az_name = "AZ-2", az_id = null, purpose = "private_database",
      cidr    = "10.50.21.0/24", status = "configured", lifecycle = "existing-or-proposed"
    }
    production_db_az3 = {
      account = "production", environment = "production", region = "not-recorded",
      vpc     = "production", az_name = "AZ-3", az_id = null, purpose = "private_database",
      cidr    = "10.50.22.0/24", status = "configured", lifecycle = "existing-or-proposed"
    }
    staging_app_az1 = {
      account = "staging", environment = "staging", region = "not-recorded",
      vpc     = "stage", az_name = "AZ-1", az_id = null, purpose = "private_application",
      cidr    = "10.60.10.0/24", status = "configured", lifecycle = "existing-or-proposed"
    }
    staging_app_az2 = {
      account = "staging", environment = "staging", region = "not-recorded",
      vpc     = "stage", az_name = "AZ-2", az_id = null, purpose = "private_application",
      cidr    = "10.60.11.0/24", status = "configured", lifecycle = "existing-or-proposed"
    }
    staging_app_az3 = {
      account = "staging", environment = "staging", region = "not-recorded",
      vpc     = "stage", az_name = "AZ-3", az_id = null, purpose = "private_application",
      cidr    = "10.60.12.0/24", status = "configured", lifecycle = "existing-or-proposed"
    }
    development_app_az1 = {
      account = "development", environment = "development", region = "not-recorded",
      vpc     = "dev", az_name = "AZ-1", az_id = null, purpose = "private_application",
      cidr    = "10.70.10.0/24", status = "configured", lifecycle = "existing-or-proposed"
    }
    development_app_az2 = {
      account = "development", environment = "development", region = "not-recorded",
      vpc     = "dev", az_name = "AZ-2", az_id = null, purpose = "private_application",
      cidr    = "10.70.11.0/24", status = "configured", lifecycle = "existing-or-proposed"
    }
    development_app_az3 = {
      account = "development", environment = "development", region = "not-recorded",
      vpc     = "dev", az_name = "AZ-3", az_id = null, purpose = "private_application",
      cidr    = "10.70.12.0/24", status = "configured", lifecycle = "existing-or-proposed"
    }
    sandbox_app_az1 = {
      account = "sandbox", environment = "sandbox", region = "not-recorded",
      vpc     = "sandbox", az_name = "AZ-1", az_id = null, purpose = "private_application",
      cidr    = "10.80.10.0/24", status = "configured", lifecycle = "existing-or-proposed"
    }
    sandbox_app_az2 = {
      account = "sandbox", environment = "sandbox", region = "not-recorded",
      vpc     = "sandbox", az_name = "AZ-2", az_id = null, purpose = "private_application",
      cidr    = "10.80.11.0/24", status = "configured", lifecycle = "existing-or-proposed"
    }
    sandbox_app_az3 = {
      account = "sandbox", environment = "sandbox", region = "not-recorded",
      vpc     = "sandbox", az_name = "AZ-3", az_id = null, purpose = "private_application",
      cidr    = "10.80.12.0/24", status = "configured", lifecycle = "existing-or-proposed"
    }
  }

  external_networks = {
    route_destination_10_30 = {
      cidr       = "10.30.0.0/16"
      name       = "Unverified route destination"
      purpose    = "Referenced as a Transit Gateway route destination"
      status     = "proposed"
      owner      = "not-recorded"
      region     = "not-recorded"
      lifecycle  = "unverified"
      connection = "transit_gateway_or_hybrid"
      source     = "Shared Services and spoke environment route examples"
      approval   = "Ownership and deployment not verified"
    }
  }

  reserved_ranges = {}

  # No range is marked available: it would require live AWS and connected-network inventory.
  available_ranges = {}

  status_definitions = {
    deployed   = "Confirmed by live AWS inventory or approved state evidence"
    configured = "Present in repository configuration; deployment status unverified"
    reserved   = "Approved for a specific future allocation and protected from assignment"
    proposed   = "A planning candidate or unverified route; not approved"
    available  = "Checked against all known allocations and connected networks"
  }

  cidr_metrics = {
    for key, cidr in merge(
      { for key, vpc in local.vpcs : vpc.cidr => vpc.cidr if vpc.cidr != null },
      { for key, subnet in local.subnets : subnet.cidr => subnet.cidr },
      { for key, external in local.external_networks : external.cidr => external.cidr },
      { for key, reserved in local.reserved_ranges : reserved.cidr => reserved.cidr },
      ) : key => {
      cidr = cidr
      start = floor(
        (
          tonumber(split(".", split("/", cidr)[0])[0]) * 16777216 +
          tonumber(split(".", split("/", cidr)[0])[1]) * 65536 +
          tonumber(split(".", split("/", cidr)[0])[2]) * 256 +
          tonumber(split(".", split("/", cidr)[0])[3])
        ) / pow(2, 32 - tonumber(split("/", cidr)[1]))
      ) * pow(2, 32 - tonumber(split("/", cidr)[1]))
      end = (
        floor(
          (
            tonumber(split(".", split("/", cidr)[0])[0]) * 16777216 +
            tonumber(split(".", split("/", cidr)[0])[1]) * 65536 +
            tonumber(split(".", split("/", cidr)[0])[2]) * 256 +
            tonumber(split(".", split("/", cidr)[0])[3])
          ) / pow(2, 32 - tonumber(split("/", cidr)[1]))
        ) + 1
      ) * pow(2, 32 - tonumber(split("/", cidr)[1])) - 1
    }
  }

  vpc_entries = [
    for key, vpc in local.vpcs : {
      key     = key
      account = vpc.account
      cidr    = vpc.cidr
      status  = vpc.status
    } if vpc.cidr != null
  ]

  subnet_entries = [
    for key, subnet in local.subnets : {
      key     = key
      account = subnet.account
      cidr    = subnet.cidr
      status  = subnet.status
    }
  ]

  exact_duplicate_conflicts = distinct(flatten([
    for i, first in concat(local.vpc_entries, local.subnet_entries) : [
      for j, second in concat(local.vpc_entries, local.subnet_entries) :
      j > i && first.cidr == second.cidr
      ? "Exact duplicate CIDR ${first.cidr} used by ${first.key} and ${second.key}"
      : ""
    ]
  ]))

  vpc_overlap_conflicts = distinct(flatten([
    for i, first in local.vpc_entries : [
      for j, second in local.vpc_entries :
      j > i && (
        local.cidr_metrics[first.cidr].start <= local.cidr_metrics[second.cidr].end &&
        local.cidr_metrics[second.cidr].start <= local.cidr_metrics[first.cidr].end
      )
      ? "Overlapping VPC CIDRs ${first.cidr} (${first.key}) and ${second.cidr} (${second.key})"
      : ""
    ]
  ]))

  subnet_overlap_conflicts = distinct(flatten([
    for i, first in local.subnet_entries : [
      for j, second in local.subnet_entries :
      j > i && (
        local.cidr_metrics[first.cidr].start <= local.cidr_metrics[second.cidr].end &&
        local.cidr_metrics[second.cidr].start <= local.cidr_metrics[first.cidr].end
      )
      ? "Overlapping subnet CIDRs ${first.cidr} (${first.key}) and ${second.cidr} (${second.key})"
      : ""
    ]
  ]))

  subnet_containment_conflicts = distinct(flatten([
    for subnet_key, subnet in local.subnets : [
      for vpc_key, vpc in local.vpcs :
      !(
        local.cidr_metrics[vpc.cidr].start <= local.cidr_metrics[subnet.cidr].start &&
        local.cidr_metrics[subnet.cidr].end <= local.cidr_metrics[vpc.cidr].end
      )
      ? "Subnet ${subnet.cidr} (${subnet_key}) is outside parent VPC ${vpc.cidr} (${vpc_key})"
      : ""
      if vpc.name == subnet.vpc && vpc.cidr != null
    ]
  ]))

  external_conflicts = distinct(flatten([
    for external_key, external in local.external_networks : [
      for vpc_key, vpc in local.vpcs :
      (
        local.cidr_metrics[external.cidr].start <= local.cidr_metrics[vpc.cidr].end &&
        local.cidr_metrics[vpc.cidr].start <= local.cidr_metrics[external.cidr].end
      )
      ? "External network ${external.cidr} (${external_key}) overlaps VPC ${vpc.cidr} (${vpc_key})"
      : ""
      if vpc.cidr != null
    ]
  ]))

  reserved_conflicts = distinct(concat(
    flatten([
      for reserved_key, reserved in local.reserved_ranges : [
        for vpc_key, vpc in local.vpcs :
        local.cidr_metrics[reserved.cidr].start <= local.cidr_metrics[vpc.cidr].end &&
        local.cidr_metrics[vpc.cidr].start <= local.cidr_metrics[reserved.cidr].end
        ? "Reserved range ${reserved.cidr} (${reserved_key}) conflicts with VPC ${vpc.cidr} (${vpc_key})"
        : ""
        if vpc.cidr != null
      ]
    ]),
    flatten([
      for reserved_key, reserved in local.reserved_ranges : [
        for subnet_key, subnet in local.subnets :
        local.cidr_metrics[reserved.cidr].start <= local.cidr_metrics[subnet.cidr].end &&
        local.cidr_metrics[subnet.cidr].start <= local.cidr_metrics[reserved.cidr].end
        ? "Reserved range ${reserved.cidr} (${reserved_key}) conflicts with subnet ${subnet.cidr} (${subnet_key})"
        : ""
      ]
    ]),
    flatten([
      for reserved_key, reserved in local.reserved_ranges : [
        for external_key, external in local.external_networks :
        local.cidr_metrics[reserved.cidr].start <= local.cidr_metrics[external.cidr].end &&
        local.cidr_metrics[external.cidr].start <= local.cidr_metrics[reserved.cidr].end
        ? "Reserved range ${reserved.cidr} (${reserved_key}) conflicts with external network ${external.cidr} (${external_key})"
        : ""
      ]
    ]),
  ))

  validation_errors = distinct(concat(
    [for conflict in local.exact_duplicate_conflicts : conflict if conflict != ""],
    [for conflict in local.vpc_overlap_conflicts : conflict if conflict != ""],
    [for conflict in local.subnet_overlap_conflicts : conflict if conflict != ""],
    [for conflict in local.subnet_containment_conflicts : conflict if conflict != ""],
    [for conflict in local.external_conflicts : conflict if conflict != ""],
    [for conflict in local.reserved_conflicts : conflict if conflict != ""],
  ))
}

check "cidr_registry_validation" {
  assert {
    condition     = length(local.validation_errors) == 0
    error_message = "CIDR registry validation failed: ${join("; ", local.validation_errors)}"
  }
}

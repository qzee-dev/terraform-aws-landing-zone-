run "catalogue_passes_validation" {
  command = plan

  assert {
    condition     = output.is_valid
    error_message = "The CIDR catalogue contains a duplicate, overlap, or containment conflict."
  }

  assert {
    condition     = length(output.validation_errors) == 0
    error_message = "The CIDR catalogue validation_errors output must be empty."
  }

  assert {
    condition     = contains(keys(output.vpcs), "shared_services_main")
    error_message = "The shared-services VPC must be represented."
  }

  assert {
    condition     = contains(keys(output.subnets), "production_db_az1")
    error_message = "The production database subnet allocation must be represented."
  }

  assert {
    condition     = length(output.available_ranges) == 0
    error_message = "No range may be marked available without live enterprise inventory."
  }
}

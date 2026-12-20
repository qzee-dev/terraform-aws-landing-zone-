terraform {
  required_version = ">= 1.10.0"
}

locals {
  environments = toset([
    "management",
    "security",
    "log-archive",
    "network",
    "shared-services",
    "workload-dev",
    "workload-stage",
    "workload-prod",
    "sandbox",
  ])
}

data "terraform_remote_state" "execution_roles" {
  for_each = local.environments

  backend   = "s3"
  workspace = each.key

  config = {
    bucket              = var.state_bucket_name
    key                 = "execution-roles/terraform.tfstate"
    region              = var.aws_region
    encrypt             = true
    kms_key_id          = var.state_kms_key_arn
    allowed_account_ids = [var.management_account_id]
  }
}

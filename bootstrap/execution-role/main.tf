terraform {
  required_version = ">= 1.10.0"

  backend "s3" {}

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "= 5.100.0"
    }
  }
}

provider "aws" {
  region              = var.aws_region
  allowed_account_ids = [var.target_account_id]

  assume_role {
    role_arn = var.bootstrap_role_arn
  }
}

module "terraform_execution_role" {
  source = "../../modules/cross-account-deployment-role"

  role_name                 = var.role_name
  description               = "Terraform execution role for the ${var.environment_name} environment."
  trusted_pipeline_role_arn = var.trusted_pipeline_role_arn
  permissions_policy_json   = var.permissions_policy_json
}

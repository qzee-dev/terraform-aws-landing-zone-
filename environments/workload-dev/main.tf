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
  allowed_account_ids = [var.expected_account_id]

  assume_role {
    role_arn = var.terraform_role_arn
  }
}

module "dev" {
  source = "../../modules/workloads/dev"

  environment = "Dev"
  vpc_cidr    = var.vpc_cidr
}

module "transit_gateway_spoke" {
  source = "../../modules/transit-gateway-spoke"

  transit_gateway_id = var.transit_gateway_id
  vpc_id             = module.dev.vpc_id
  subnet_ids         = module.dev.app_subnet_ids
  route_table_id     = module.dev.route_table_id
  route_cidrs        = var.transit_route_cidrs
}

module "config_recorder" {
  source = "../../modules/config-recorder"
}

module "pipeline_deployment_role" {
  count  = var.deployment_pipeline_role_arn == "" ? 0 : 1
  source = "../../modules/cross-account-deployment-role"

  role_name                 = "GitHubDevDeploymentRole"
  description               = "Development deployment role trusted by the approved Shared Services pipeline."
  trusted_pipeline_role_arn = var.deployment_pipeline_role_arn
  permissions_policy_json   = var.deployment_permissions_policy_json
}

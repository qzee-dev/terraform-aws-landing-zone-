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

module "shared_services" {
  source = "../../modules/network"

  vpcs = {
    shared_services = {
      cidr_block  = var.shared_services_vpc_cidr
      environment = "SharedServices"
    }
  }
}

module "active_directory" {
  source = "../../modules/active-directory"

  directory_name = var.ad_directory_name
  vpc_id         = module.shared_services.vpc_ids["shared_services"]
  subnet_ids     = slice(module.shared_services.subnet_ids["shared_services"], 0, 2)
  password       = var.ad_password
}

resource "aws_security_group" "dns_resolver" {
  name        = "shared-services-dns-resolver"
  description = "Allow DNS queries from the shared-services VPC."
  vpc_id      = module.shared_services.vpc_ids["shared_services"]

  ingress {
    description = "Shared-services DNS UDP"
    from_port   = 53
    to_port     = 53
    protocol    = "udp"
    cidr_blocks = concat([var.shared_services_vpc_cidr], tolist(var.transit_route_cidrs))
  }

  ingress {
    description = "Shared-services DNS TCP"
    from_port   = 53
    to_port     = 53
    protocol    = "tcp"
    cidr_blocks = concat([var.shared_services_vpc_cidr], tolist(var.transit_route_cidrs))
  }

  egress {
    description = "DNS UDP to approved transit routes"
    from_port   = 53
    to_port     = 53
    protocol    = "udp"
    cidr_blocks = tolist(var.transit_route_cidrs)
  }

  egress {
    description = "DNS TCP to approved transit routes"
    from_port   = 53
    to_port     = 53
    protocol    = "tcp"
    cidr_blocks = tolist(var.transit_route_cidrs)
  }
}

module "dns" {
  source = "../../modules/dns"

  private_zone_name   = var.dns_zone_name
  vpc_id              = module.shared_services.vpc_ids["shared_services"]
  security_group_id   = aws_security_group.dns_resolver.id
  inbound_subnet_ids  = module.shared_services.subnet_ids["shared_services"]
  outbound_subnet_ids = module.shared_services.subnet_ids["shared_services"]
}

module "transit_gateway_spoke" {
  source = "../../modules/transit-gateway-spoke"

  transit_gateway_id = var.transit_gateway_id
  vpc_id             = module.shared_services.vpc_ids["shared_services"]
  subnet_ids         = module.shared_services.subnet_ids["shared_services"]
  route_table_id     = module.shared_services.route_table_ids["shared_services"]
  route_cidrs        = var.transit_route_cidrs
}

module "config_recorder" {
  source = "../../modules/config-recorder"
}

resource "aws_iam_openid_connect_provider" "github" {
  count = length(var.github_pipelines) > 0 && var.create_github_oidc_provider ? 1 : 0

  url             = "https://token.actions.githubusercontent.com"
  client_id_list  = ["sts.amazonaws.com"]
  thumbprint_list = var.github_oidc_thumbprints
}

locals {
  github_oidc_provider_arn = var.create_github_oidc_provider ? try(
    aws_iam_openid_connect_provider.github[0].arn,
    ""
  ) : var.existing_github_oidc_provider_arn
}

module "github_actions" {
  for_each = var.github_pipelines
  source   = "../../modules/github-actions"

  role_name                   = each.value.role_name
  oidc_provider_arn           = local.github_oidc_provider_arn
  allowed_subjects            = each.value.allowed_subjects
  target_deployment_role_arns = each.value.target_deployment_role_arns
}

module "platform_automation_role" {
  count  = var.platform_pipeline_role_arn == "" ? 0 : 1
  source = "../../modules/cross-account-deployment-role"

  role_name                 = "PlatformAutomationRole"
  description               = "Shared Services platform automation role trusted by its exact GitHub pipeline role."
  trusted_pipeline_role_arn = var.platform_pipeline_role_arn
  permissions_policy_json   = var.platform_automation_policy_json
}

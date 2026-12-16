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

resource "aws_organizations_delegated_administrator" "identity_center" {
  account_id        = var.identity_center_delegated_admin_account_id
  service_principal = "sso.amazonaws.com"
}

resource "aws_organizations_delegated_administrator" "config" {
  account_id        = var.security_account_id
  service_principal = "config.amazonaws.com"
}

resource "aws_guardduty_detector" "management" {
  enable = true
}

resource "aws_guardduty_organization_admin_account" "security" {
  admin_account_id = var.security_account_id

  depends_on = [aws_guardduty_detector.management]
}

resource "aws_securityhub_account" "management" {}

resource "aws_securityhub_organization_admin_account" "security" {
  admin_account_id = var.security_account_id

  depends_on = [aws_securityhub_account.management]
}

resource "aws_cloudtrail" "organization" {
  name                          = "organization-trail"
  s3_bucket_name                = var.log_archive_bucket_name
  kms_key_id                    = var.log_archive_kms_key_arn
  is_organization_trail         = true
  is_multi_region_trail         = true
  include_global_service_events = true
  enable_log_file_validation    = true
  cloud_watch_logs_group_arn    = "${aws_cloudwatch_log_group.organization_trail.arn}:*"
  cloud_watch_logs_role_arn     = aws_iam_role.cloudtrail_cloudwatch.arn
  sns_topic_name                = aws_sns_topic.organization_trail.name
}

resource "aws_cloudwatch_log_group" "organization_trail" {
  name              = "/aws/cloudtrail/organization"
  retention_in_days = 365
  kms_key_id        = var.log_archive_kms_key_arn
}

resource "aws_iam_role" "cloudtrail_cloudwatch" {
  name = "OrganizationCloudTrailCloudWatchRole"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "cloudtrail.amazonaws.com" }
      Action    = "sts:AssumeRole"
    }]
  })
}

resource "aws_iam_role_policy" "cloudtrail_cloudwatch" {
  name = "OrganizationCloudTrailCloudWatchPolicy"
  role = aws_iam_role.cloudtrail_cloudwatch.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Action = [
        "logs:CreateLogStream",
        "logs:PutLogEvents",
      ]
      Resource = "${aws_cloudwatch_log_group.organization_trail.arn}:*"
    }]
  })
}

resource "aws_sns_topic" "organization_trail" {
  name              = "organization-trail-notifications"
  kms_master_key_id = var.log_archive_kms_key_arn
}

module "config_recorder" {
  source = "../../modules/config-recorder"
}

module "iam_identity_center" {
  source = "../../modules/iam-identity-center"

  permission_sets = var.identity_center_permission_sets
  assignments     = var.identity_center_assignments
}

variable "aws_region" {
  type    = string
  default = "us-east-1"
}

variable "log_archive_bucket_name" {
  description = "CloudTrail destination bucket created by the log-archive environment."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9][a-z0-9.-]{1,61}[a-z0-9]$", var.log_archive_bucket_name))
    error_message = "Use the actual globally unique S3 bucket name from the log-archive environment."
  }
}

variable "log_archive_kms_key_arn" {
  description = "KMS key ARN created with the central CloudTrail bucket."
  type        = string

  validation {
    condition     = can(regex("^arn:aws:kms:[a-z0-9-]+:[0-9]{12}:key/[a-f0-9-]+$", var.log_archive_kms_key_arn))
    error_message = "Use the actual KMS key ARN output by the log-archive environment."
  }
}

variable "expected_account_id" {
  description = "AWS account ID expected to run this environment."
  type        = string

  validation {
    condition     = can(regex("^[0-9]{12}$", var.expected_account_id))
    error_message = "Use the actual 12-digit management account ID."
  }
}

variable "terraform_role_arn" {
  description = "Role assumed to manage this AWS account."
  type        = string

  validation {
    condition     = can(regex("^arn:aws:iam::[0-9]{12}:role/.+$", var.terraform_role_arn))
    error_message = "Use the actual IAM role ARN for this environment."
  }
}

variable "identity_center_delegated_admin_account_id" {
  description = "Member account hosting the IAM Identity Center workforce identity source."
  type        = string

  validation {
    condition     = can(regex("^[0-9]{12}$", var.identity_center_delegated_admin_account_id))
    error_message = "Use the actual 12-digit shared-services or dedicated identity account ID."
  }
}

variable "security_account_id" {
  description = "Security tooling account ID output by bootstrap."
  type        = string

  validation {
    condition     = can(regex("^[0-9]{12}$", var.security_account_id))
    error_message = "Use the actual 12-digit security account ID from bootstrap."
  }
}

variable "identity_center_permission_sets" {
  description = "Identity Center permission sets with customer-reviewed policy documents."
  type = map(object({
    description         = string
    session_duration    = string
    managed_policy_arns = set(string)
    inline_policy_json  = string
  }))
  default = {}
}

variable "identity_center_assignments" {
  description = "Approved Identity Center group assignments by permission set and account."
  type = map(object({
    permission_set_name = string
    principal_id        = string
    target_account_ids  = set(string)
  }))
  default = {}
}

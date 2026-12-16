variable "aws_region" {
  description = "AWS region used by the provider."
  type        = string
  default     = "us-east-1"
}

variable "environment_name" {
  description = "Landing-zone environment whose account receives the execution role."
  type        = string

  validation {
    condition = contains([
      "management",
      "security",
      "log-archive",
      "network",
      "shared-services",
      "workload-dev",
      "workload-stage",
      "workload-prod",
      "sandbox",
    ], var.environment_name)
    error_message = "Use one of the nine environment names from the landing zone."
  }
}

variable "target_account_id" {
  description = "12-digit AWS account ID where the execution role will be created."
  type        = string

  validation {
    condition     = can(regex("^[0-9]{12}$", var.target_account_id))
    error_message = "Use the actual 12-digit target account ID."
  }
}

variable "bootstrap_role_arn" {
  description = "Existing authorized role in the target account used only to create the Terraform execution role."
  type        = string

  validation {
    condition = can(regex(
      "^arn:aws:iam::${var.target_account_id}:role/.+$",
      var.bootstrap_role_arn
    ))
    error_message = "Use an existing IAM role ARN in the target account."
  }
}

variable "role_name" {
  description = "Name of the target-account Terraform execution role."
  type        = string
  default     = "TerraformExecutionRole"

  validation {
    condition     = can(regex("^[A-Za-z0-9+=,.@_-]{1,64}$", var.role_name))
    error_message = "Use a valid IAM role name of at most 64 characters."
  }
}

variable "trusted_pipeline_role_arn" {
  description = "Exact Shared Services GitHub Actions pipeline role ARN allowed to assume the execution role."
  type        = string

  validation {
    condition     = can(regex("^arn:aws:iam::[0-9]{12}:role/.+$", var.trusted_pipeline_role_arn))
    error_message = "Use the IAM role ARN output for the approved Shared Services GitHub Actions pipeline."
  }
}

variable "permissions_policy_json" {
  description = "Reviewed IAM policy JSON granting only the permissions required by this environment's Terraform root."
  type        = string

  validation {
    condition     = can(jsondecode(var.permissions_policy_json).Statement)
    error_message = "Provide valid IAM policy JSON with a Statement field."
  }
}

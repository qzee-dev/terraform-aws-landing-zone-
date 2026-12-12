variable "role_name" {
  type = string
}

variable "description" {
  type = string
}

variable "trusted_pipeline_role_arn" {
  description = "Exact source pipeline role ARN in the Shared Services or tooling account."
  type        = string

  validation {
    condition     = can(regex("^arn:aws:iam::[0-9]{12}:role/.+$", var.trusted_pipeline_role_arn))
    error_message = "Use the exact IAM role ARN of the approved pipeline principal."
  }
}

variable "permissions_policy_json" {
  description = "Reviewed target-account deployment permissions; scope actions and resources to this workload."
  type        = string

  validation {
    condition     = can(jsondecode(var.permissions_policy_json))
    error_message = "permissions_policy_json must be valid JSON."
  }
}

variable "max_session_duration" {
  type    = number
  default = 3600

  validation {
    condition     = var.max_session_duration >= 3600 && var.max_session_duration <= 43200
    error_message = "The IAM role session duration must be between 3600 and 43200 seconds."
  }
}

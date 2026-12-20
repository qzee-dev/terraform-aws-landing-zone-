variable "state_bucket_name" {
  description = "Bootstrap state bucket name from the bootstrap outputs."
  type        = string
}

variable "aws_region" {
  description = "Region containing the bootstrap state bucket."
  type        = string
}

variable "management_account_id" {
  description = "Management account ID that owns the bootstrap state bucket."
  type        = string

  validation {
    condition     = can(regex("^[0-9]{12}$", var.management_account_id))
    error_message = "Use the actual 12-digit management account ID."
  }
}

variable "state_kms_key_arn" {
  description = "Bootstrap state KMS key ARN from the bootstrap outputs."
  type        = string

  validation {
    condition     = can(regex("^arn:aws:kms:[^:]+:[0-9]{12}:key/.+$", var.state_kms_key_arn))
    error_message = "Use the KMS key ARN output by the bootstrap root."
  }
}

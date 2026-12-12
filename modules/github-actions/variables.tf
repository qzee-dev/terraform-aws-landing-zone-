variable "role_name" {
  description = "Name of the central GitHub Actions pipeline role."
  type        = string
  default     = "GitHubActionsPipelineRole"
}

variable "oidc_provider_arn" {
  description = "GitHub OIDC provider ARN in this AWS account."
  type        = string

  validation {
    condition = can(regex(
      "^arn:aws:iam::[0-9]{12}:oidc-provider/token\\.actions\\.githubusercontent\\.com$",
      var.oidc_provider_arn
    ))
    error_message = "Use the GitHub OIDC provider ARN in the same AWS account."
  }
}

variable "allowed_subjects" {
  description = "Exact GitHub OIDC subject claims, such as repo:org/repo:environment:production."
  type        = set(string)

  validation {
    condition     = length(var.allowed_subjects) > 0 && alltrue([for subject in var.allowed_subjects : !strcontains(subject, "*")])
    error_message = "Supply at least one exact GitHub OIDC subject; wildcard subjects are not allowed."
  }
}

variable "target_deployment_role_arns" {
  description = "Exact cross-account deployment role ARNs this pipeline may assume."
  type        = set(string)
  default     = []

  validation {
    condition = alltrue([
      for role_arn in var.target_deployment_role_arns :
      can(regex("^arn:aws:iam::[0-9]{12}:role/.+$", role_arn))
    ])
    error_message = "Each target must be an IAM role ARN in the commercial AWS partition."
  }
}


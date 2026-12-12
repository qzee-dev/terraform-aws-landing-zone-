variable "topic_name" {
  type    = string
  default = "landing-zone-break-glass-alerts"

  validation {
    condition     = length(var.topic_name) <= 42
    error_message = "topic_name must be at most 42 characters so derived EventBridge rule names stay within AWS limits."
  }
}

variable "alert_emails" {
  description = "Security contacts subscribed to this account's root and sensitive IAM alerts."
  type        = set(string)
  default     = []

  validation {
    condition = alltrue([
      for email in var.alert_emails :
      can(regex("^[^@]+@[^@]+\\.[^@]+$", email))
    ])
    error_message = "alert_emails must contain valid email addresses."
  }
}

variable "emergency_role_arns" {
  description = "Exact emergency IAM role ARNs whose AssumeRole activity should alert."
  type        = set(string)
  default     = []

  validation {
    condition = alltrue([
      for role_arn in var.emergency_role_arns :
      can(regex("^arn:aws:iam::[0-9]{12}:role/.+$", role_arn))
    ])
    error_message = "Use exact emergency role ARNs."
  }
}

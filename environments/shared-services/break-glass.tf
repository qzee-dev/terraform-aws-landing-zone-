variable "break_glass_alert_emails" {
  description = "Approved security contacts for Shared Services root and IAM alerts."
  type        = set(string)
  default     = []
}

variable "break_glass_emergency_role_arns" {
  description = "Exact emergency IAM role ARNs monitored in the Shared Services account."
  type        = set(string)
  default     = []
}

module "break_glass_monitoring" {
  source = "../../modules/break-glass-monitoring"

  topic_name          = "landing-zone-shared-services-break-glass"
  alert_emails        = var.break_glass_alert_emails
  emergency_role_arns = var.break_glass_emergency_role_arns
}

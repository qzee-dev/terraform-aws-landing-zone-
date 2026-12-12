variable "aws_region" {
  type    = string
  default = "us-east-1"
}

variable "expected_account_id" {
  description = "AWS account ID expected to run this environment."
  type        = string

  validation {
    condition     = can(regex("^[0-9]{12}$", var.expected_account_id))
    error_message = "Use the actual 12-digit shared-services account ID."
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

variable "transit_gateway_id" {
  description = "Transit Gateway ID output by the network environment."
  type        = string

  validation {
    condition     = can(regex("^tgw-[0-9a-f]{17}$", var.transit_gateway_id))
    error_message = "Use the Transit Gateway ID output by the network environment."
  }
}

variable "transit_route_cidrs" {
  description = "Approved internal or on-premises CIDRs routed to the Transit Gateway."
  type        = set(string)
}

variable "shared_services_vpc_cidr" {
  description = "CIDR block for the shared-services VPC."
  type        = string
  default     = "10.40.0.0/16"
}

variable "ad_password" {
  type      = string
  sensitive = true

  validation {
    condition     = !strcontains(var.ad_password, "<") && !strcontains(var.ad_password, ">")
    error_message = "Inject the real AD password through a secret manager or CI secret."
  }
}

variable "ad_directory_name" {
  description = "Fully qualified DNS name for AWS Managed Microsoft AD."
  type        = string

  validation {
    condition     = length(trimspace(var.ad_directory_name)) > 0 && !strcontains(var.ad_directory_name, "<")
    error_message = "Set the approved fully qualified AD DNS domain name."
  }
}

variable "dns_zone_name" {
  description = "Private DNS zone for the company."
  type        = string

  validation {
    condition     = !strcontains(var.dns_zone_name, "<") && !strcontains(var.dns_zone_name, ">")
    error_message = "Replace the DNS zone placeholder with the approved private domain."
  }
}

variable "github_pipelines" {
  description = "Independent GitHub pipeline roles, each restricted to exact subjects and target role ARNs."
  type = map(object({
    role_name                   = string
    allowed_subjects            = set(string)
    target_deployment_role_arns = set(string)
  }))
  default = {}

  validation {
    condition = alltrue([
      for pipeline in values(var.github_pipelines) :
      length(pipeline.allowed_subjects) > 0 &&
      alltrue([for subject in pipeline.allowed_subjects : !strcontains(subject, "*")]) &&
      alltrue([
        for role_arn in pipeline.target_deployment_role_arns :
        can(regex("^arn:aws:iam::[0-9]{12}:role/.+$", role_arn))
      ])
    ])
    error_message = "Each pipeline requires exact non-wildcard OIDC subjects and valid target role ARNs."
  }
}

variable "create_github_oidc_provider" {
  description = "Create the account-level GitHub OIDC provider. Set false if it already exists."
  type        = bool
  default     = true
}

variable "existing_github_oidc_provider_arn" {
  description = "Existing GitHub OIDC provider ARN when create_github_oidc_provider is false."
  type        = string
  default     = ""

  validation {
    condition = length(var.github_pipelines) == 0 || var.create_github_oidc_provider || (
      can(regex(
        "^arn:aws:iam::[0-9]{12}:oidc-provider/token\\.actions\\.githubusercontent\\.com$",
        var.existing_github_oidc_provider_arn
      )) &&
      endswith(
        var.existing_github_oidc_provider_arn,
        ":${var.expected_account_id}:oidc-provider/token.actions.githubusercontent.com"
      )
    )
    error_message = "Configure the existing GitHub OIDC provider ARN when pipelines are enabled and provider creation is disabled."
  }
}

variable "github_oidc_thumbprints" {
  description = "Verified CA thumbprints for a newly created GitHub OIDC provider."
  type        = list(string)
  default     = ["6938fd4d98bab03faadb97b34396831e3780aea1"]

  validation {
    condition     = length(var.github_oidc_thumbprints) > 0 && alltrue([for thumbprint in var.github_oidc_thumbprints : can(regex("^[A-Fa-f0-9]{40}$", thumbprint))])
    error_message = "Provide one or more verified 40-character hexadecimal OIDC thumbprints."
  }
}

variable "platform_pipeline_role_arn" {
  description = "Exact GitHub pipeline role ARN allowed to assume PlatformAutomationRole; empty disables it."
  type        = string
  default     = ""

  validation {
    condition = var.platform_pipeline_role_arn == "" || (
      can(regex("^arn:aws:iam::[0-9]{12}:role/.+$", var.platform_pipeline_role_arn)) &&
      can(jsondecode(var.platform_automation_policy_json))
    )
    error_message = "When enabling platform automation, provide the exact pipeline role ARN and valid reviewed permissions policy."
  }
}

variable "platform_automation_policy_json" {
  description = "Reviewed Shared Services automation policy, scoped to resources owned by the platform team."
  type        = string
  default     = ""
}

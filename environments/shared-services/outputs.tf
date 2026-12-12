output "active_directory_id" {
  description = "AWS Directory Service ID to select when connecting AD to IAM Identity Center."
  value       = module.active_directory.directory_id
}

output "transit_gateway_attachment_id" {
  value = module.transit_gateway_spoke.attachment_id
}

output "github_actions_pipeline_role_arns" {
  description = "GitHub OIDC pipeline role ARNs keyed by separately configured pipeline."
  value = {
    for pipeline, role in module.github_actions :
    pipeline => role.pipeline_role_arn
  }
}

output "platform_automation_role_arn" {
  description = "Shared Services platform automation role ARN; empty when disabled."
  value       = try(module.platform_automation_role[0].role_arn, "")
}

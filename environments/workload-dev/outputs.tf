output "transit_gateway_attachment_id" {
  value = module.transit_gateway_spoke.attachment_id
}

output "deployment_role_arn" {
  description = "Development deployment role ARN; empty when deployment role configuration is disabled."
  value       = try(module.pipeline_deployment_role[0].role_arn, "")
}

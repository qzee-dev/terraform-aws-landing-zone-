output "terraform_role_arn" {
  description = "Set this value as terraform_role_arn in the matching environment's local tfvars file."
  value       = module.terraform_execution_role.role_arn
}

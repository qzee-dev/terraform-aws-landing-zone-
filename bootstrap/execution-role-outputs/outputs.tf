output "terraform_role_arns" {
  description = "Terraform execution role ARNs for all nine environments, keyed by environment."
  value = {
    for environment, state in data.terraform_remote_state.execution_roles :
    environment => state.outputs.terraform_role_arn
  }
}

output "management_terraform_role_arn" {
  value = data.terraform_remote_state.execution_roles["management"].outputs.terraform_role_arn
}

output "security_terraform_role_arn" {
  value = data.terraform_remote_state.execution_roles["security"].outputs.terraform_role_arn
}

output "log_archive_terraform_role_arn" {
  value = data.terraform_remote_state.execution_roles["log-archive"].outputs.terraform_role_arn
}

output "network_terraform_role_arn" {
  value = data.terraform_remote_state.execution_roles["network"].outputs.terraform_role_arn
}

output "shared_services_terraform_role_arn" {
  value = data.terraform_remote_state.execution_roles["shared-services"].outputs.terraform_role_arn
}

output "workload_dev_terraform_role_arn" {
  value = data.terraform_remote_state.execution_roles["workload-dev"].outputs.terraform_role_arn
}

output "workload_stage_terraform_role_arn" {
  value = data.terraform_remote_state.execution_roles["workload-stage"].outputs.terraform_role_arn
}

output "workload_prod_terraform_role_arn" {
  value = data.terraform_remote_state.execution_roles["workload-prod"].outputs.terraform_role_arn
}

output "sandbox_terraform_role_arn" {
  value = data.terraform_remote_state.execution_roles["sandbox"].outputs.terraform_role_arn
}

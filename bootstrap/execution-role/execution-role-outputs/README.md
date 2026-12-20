# Execution role outputs

This Terraform root gathers the execution-role outputs from all nine
`bootstrap/execution-role` workspaces. It does not create or modify AWS
resources.

First apply `bootstrap/execution-role` in each of its nine workspaces. Then:

1. Copy `terraform.tfvars.example` to a local `terraform.tfvars` and fill it
   with the bootstrap outputs.
2. Authenticate with the management-account identity that can read the
   bootstrap S3 state bucket and decrypt it with the bootstrap KMS key.
3. Run:

   ```sh
   terraform -chdir=bootstrap/execution-role-outputs init
   terraform -chdir=bootstrap/execution-role-outputs apply
   terraform -chdir=bootstrap/execution-role-outputs output
   ```

The final command displays `terraform_role_arns` as one map and each
environment's ARN as a named output. All nine role workspaces must already
exist and contain the `terraform_role_arn` output.

`terraform_remote_state` requires read access to each complete state snapshot,
not only its outputs. Run this aggregator only with an identity authorized to
read those states.

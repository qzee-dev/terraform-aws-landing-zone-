# GitHub Actions Stage 2 Runbook

Stage 2 adds execution-role automation and independent environment deployment
workflows. It does not replace local deployment or modify the existing Terraform
roots.

## Prerequisites

Before running Stage 2:

1. Complete the greenfield bootstrap.
2. Configure the bootstrap OIDC role and protected `bootstrap-production` environment.
3. Create the nine environment account IDs and execution-role ARNs.
4. Create pipeline roles in Shared Services.
5. Create each environment's `TerraformStateAccess-*` role trust.
6. Store a reviewed `TERRAFORM_TFVARS` secret in each protected environment.
7. Store `PIPELINE_ROLE_ARN`, `STATE_ROLE_ARN`, and `EXECUTION_ROLE_ARN` secrets.
8. Configure each backend bucket, key, KMS key ARN, and account ID as GitHub variables.

The execution-role workflow also requires protected environment variables:

- `LZ_BOOTSTRAP_STATE_BUCKET`
- `LZ_BOOTSTRAP_KMS_KEY_ARN`
- `LZ_BOOTSTRAP_LOCK_TABLE`
- `LZ_MANAGEMENT_ACCOUNT_ID`
- `AWS_REGION`
- `LANDING_ZONE_BOOTSTRAP_ROLE_ARN`
- `EXECUTION_ROLE_TFVARS`

## Execution-role workflow

Run `.github/workflows/execution-roles.yml` for one environment at a time.

The `EXECUTION_ROLE_TFVARS` value must use the existing
`bootstrap/execution-role/terraform.tfvars.example` format. It must contain:

- `environment_name`
- `target_account_id`
- `bootstrap_role_arn`
- `trusted_pipeline_role_arn`
- `role_name`
- `permissions_policy_json`

The workflow:

1. Authenticates with the management bootstrap role.
2. Verifies the management account.
3. Initializes the existing `execution-roles/terraform.tfstate` backend.
4. Selects or creates the environment workspace.
5. Runs formatting, validation, and Checkov.
6. Generates a saved plan.
7. Requires approval in `execution-role-<environment>`.
8. Applies only the reviewed plan.

## Environment workflows

The following workflows target one existing root and one existing state:

| Workflow | Terraform root | State key |
|---|---|---|
| `management.yml` | `environments/management` | `management/terraform.tfstate` |
| `security.yml` | `environments/security` | `security/terraform.tfstate` |
| `log-archive.yml` | `environments/log-archive` | `log-archive/terraform.tfstate` |
| `network.yml` | `environments/network` | `network/terraform.tfstate` |
| `shared-services.yml` | `environments/shared-services` | `shared-services/terraform.tfstate` |
| `sandbox.yml` | `environments/sandbox` | `sandbox/terraform.tfstate` |
| `workload-dev.yml` | `environments/workload-dev` | `workload-dev/terraform.tfstate` |
| `workload-stage.yml` | `environments/workload-stage` | `workload-stage/terraform.tfstate` |
| `workload-prod.yml` | `environments/workload-prod` | `workload-prod/terraform.tfstate` |

Each workflow:

1. Authenticates to AWS using the exact environment pipeline role.
2. Verifies the state role belongs to the management account.
3. Verifies the execution role belongs to the target account.
4. Assumes the execution role temporarily and verifies the caller account.
5. Writes the existing `backend.hcl` and `terraform.tfvars` only for the runner.
6. Initializes the existing remote backend.
7. Runs formatting, validation, and Checkov.
8. Saves and uploads the plan.
9. Requires the corresponding protected GitHub Environment approval.
10. Applies only the reviewed plan.

## Required environment configuration

Configure variables in each protected environment:

| Variable pattern | Purpose |
|---|---|
| `LZ_MANAGEMENT_ACCOUNT_ID` | 12-digit management account |
| `MANAGEMENT_ACCOUNT_ID` or environment account variable | Target account ID |
| `AWS_REGION` | Deployment Region |
| `LZ_STATE_BUCKET_<ENVIRONMENT>` | Existing environment state bucket |
| `LZ_STATE_KMS_KEY_<ENVIRONMENT>` | Existing environment state KMS key |

Configure secrets in each protected environment:

| Secret | Purpose |
|---|---|
| `PIPELINE_ROLE_ARN` | GitHub OIDC pipeline role |
| `STATE_ROLE_ARN` | Matching `TerraformStateAccess-*` role |
| `EXECUTION_ROLE_ARN` | Matching `TerraformExecutionRole` |
| `TERRAFORM_TFVARS` | Complete reviewed tfvars for that root |

Do not commit `terraform.tfvars`, `backend.hcl`, plans, or state.

## Secret mapping

Reusable workflow callers must define these secrets explicitly in the protected
GitHub Environment:

| GitHub Environment secret | Reusable workflow secret |
|---|---|
| `PIPELINE_ROLE_ARN` | `pipeline_role_arn` |
| `STATE_ROLE_ARN` | `state_role_arn` |
| `EXECUTION_ROLE_ARN` | `execution_role_arn` |
| `TERRAFORM_TFVARS` | `terraform_tfvars` |

Environment workflows do not inherit unrelated repository secrets. This keeps
deployment identities and tfvars environment-scoped.

## Dependency order

Deploy in this order:

1. Execution roles.
2. Log Archive.
3. Management.
4. Security.
5. Network.
6. Shared Services.
7. Identity configuration.
8. Workload Dev.
9. Workload Stage.
10. Workload Prod.
11. Sandbox.
12. Reapply Network after spoke attachments and CIDRs are available.
13. Finalize exact state trust.

Each workflow remains independently dispatchable, but workflows do not bypass
Terraform resource prerequisites.

## State and concurrency

- Manual and CI/CD deployments use the same existing S3 state.
- S3 lockfiles protect concurrent Terraform operations.
- GitHub concurrency protects repeated workflows for the same environment.
- Before switching to manual deployment, wait for GitHub jobs to finish and verify
  that no Terraform lock remains active.

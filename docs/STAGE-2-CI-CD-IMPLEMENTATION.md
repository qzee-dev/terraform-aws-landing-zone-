# Stage 2 - Execution Roles and Independent Environment Pipelines

## Summary

Stage 2 adds CI/CD orchestration around the existing Terraform roots. It does not
replace, redesign, or duplicate the infrastructure implementation.

## Added workflows

| File | Purpose |
|---|---|
| `.github/workflows/execution-roles.yml` | Plans and applies one existing execution-role workspace |
| `.github/workflows/reusable-terraform.yml` | Reusable environment plan/approval/apply lifecycle |
| `.github/workflows/management.yml` | Independent management environment dispatch |
| `.github/workflows/security.yml` | Independent security environment dispatch |
| `.github/workflows/log-archive.yml` | Independent log-archive environment dispatch |
| `.github/workflows/network.yml` | Independent network environment dispatch |
| `.github/workflows/shared-services.yml` | Independent shared-services environment dispatch |
| `.github/workflows/sandbox.yml` | Independent sandbox environment dispatch |
| `.github/workflows/workload-dev.yml` | Independent development environment dispatch |
| `.github/workflows/workload-stage.yml` | Independent staging environment dispatch |
| `.github/workflows/workload-prod.yml` | Independent production environment dispatch |

## Reuse of existing architecture

The workflows reuse:

- `bootstrap/execution-role/`
- `bootstrap/execution-role-outputs/`
- `environments/<name>/`
- Existing S3 backend configuration.
- Existing `TerraformStateAccess-*` roles.
- Existing `TerraformExecutionRole` roles.
- Existing cross-account deployment role modules.
- Existing manual scripts and approval controls.

No Terraform root, module, environment, provider, backend, variable, or output file
was modified during Stage 2.

## Execution-role lifecycle

`execution-roles.yml`:

- Uses the management bootstrap role.
- Requires `EXECUTION_ROLE_TFVARS`.
- Initializes the existing execution-role state.
- Uses one workspace per environment.
- Runs format, validate, and Checkov.
- Generates and uploads a saved plan.
- Requires `execution-role-<environment>` approval.
- Applies only the downloaded plan.

## Environment lifecycle

Each environment workflow calls `reusable-terraform.yml`.

The reusable workflow:

- Authenticates with an exact pipeline role.
- Verifies state-role and execution-role account boundaries.
- Assumes the execution role temporarily and verifies the target account.
- Writes ephemeral `terraform.tfvars` and `backend.hcl` files.
- Initializes the existing environment remote backend.
- Runs format, validate, and Checkov.
- Generates a saved plan and plan metadata.
- Uses a protected environment for apply approval.
- Applies only the downloaded reviewed plan.

## State compatibility

Environment workflows use the existing bucket/key/KMS/key/role values supplied by
bootstrap outputs and environment variables. They do not create duplicate state
buckets or state keys.

Backend locking is supplied by `use_lockfile = true`. GitHub concurrency is scoped
per environment and supplements Terraform state locking.

## Required AWS and GitHub configuration

The workflows require:

- One exact pipeline role secret per environment.
- One exact matching state role secret per environment.
- One exact target execution role secret per environment.
- Complete reviewed environment tfvars in `TERRAFORM_TFVARS`.
- Existing backend bucket, key, KMS key, and account variables.
- Protected environment approval for each apply.

These are administrator prerequisites and were not configured in AWS or GitHub.

## Validation

- All Stage 2 workflow YAML parsed successfully.
- actionlint passed all workflows.
- No static AWS access keys or secret values were found.
- No AWS resources or Terraform apply operations were executed.
- Runtime tfvars are checked against workflow account and role inputs.
- Saved plans require matching commit SHA and workflow-run metadata.
- Apply jobs recheck target-account or management-account boundaries before apply.

## Remaining limitations

- Live OIDC, role assumption, backend initialization, and plan apply require GitHub
  and AWS administrator configuration.
- Environment tfvars contain external identity, CIDR, account, and secret inputs that
  must be reviewed per environment.
- Checkov findings must be resolved or exception-managed before deployment gates pass.
- GitHub Environment secrets and approvers must exist before protected applies run.

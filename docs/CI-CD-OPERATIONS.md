# CI/CD Operations Guide

## Before a deployment

1. Confirm the protected environment is approved for the repository and branch.
2. Confirm the pipeline, state, and execution-role secrets belong to the expected
   accounts.
3. Confirm Checkov findings are resolved or formally exempted.
4. Confirm no local or GitHub apply is active.
5. Verify that the environment tfvars contain no unresolved placeholders.
6. Review the workflow plan and approval artifact before applying.

## Plan and apply

Environment workflows generate a saved plan and require the matching protected
GitHub Environment approval. The apply job downloads that same artifact and verifies:

- Commit SHA.
- Workflow run ID.
- Root directory.
- Target AWS account.
- Execution-role account.
- Runtime tfvars account and role values.

Plans are stored as protected workflow artifacts for 30 days. Plan files may contain
sensitive values and must not be downloaded outside approved administrative systems.

## Switching from manual deployment

1. Wait for an active GitHub workflow to finish.
2. Run `terraform plan` locally before applying.
3. Verify the same backend and state key in `backend.hcl`.
4. Use Terraform locking as the shared concurrency boundary.
5. Do not run local and CI/CD applies concurrently.

## Switching to CI/CD deployment

1. Complete active local apply or wait for the local lock to release.
2. Verify the local backend matches the GitHub workflow variables.
3. Dispatch the correct environment workflow.
4. Review the plan and Checkov report.
5. Approve only the matching protected environment.

## Recovery

- If a plan artifact is missing or metadata does not match, stop and rerun the plan
  workflow.
- If state locking is held unexpectedly, inspect the lock before forcing any unlock.
- If an apply fails, preserve workflow logs and state; do not rerun with a newly
  generated plan unless the failure is understood.
- If a state migration fails, follow the existing state migration and backup
  procedures before a second apply.
- If a role assumption fails, verify the pipeline role trust, state-role trust,
  execution-role trust, and caller account independently.

## Deployment prerequisites

No AWS resources or protected GitHub environments are created by this repository
implementation. An administrator must configure:

- GitHub OIDC provider and bootstrap role.
- Protected GitHub Environments and approvers.
- Pipeline, state, and execution roles.
- Backend bucket, key, KMS key, and account variables.
- Environment tfvars and secrets.

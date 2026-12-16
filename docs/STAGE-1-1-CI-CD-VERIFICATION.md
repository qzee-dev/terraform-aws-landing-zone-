# Stage 1.1 - CI/CD Foundation Verification and Remediation

## A. Executive Summary

**Decision: Ready for additional CI/CD security remediation, but not ready to start Stage 2.**

Stage 1 workflow files are structurally valid and no infrastructure or manual scripts
were modified by this remediation. Actionlint, YAML parsing, Terraform formatting,
Terraform initialization, and Terraform validation pass for the bootstrap root.

The implementation is **not deployment-ready** until the initial AWS/OIDC trust is
established and the bootstrap Terraform Checkov baseline is resolved or receives
approved, resource-scoped exceptions. The pinned Checkov scan currently reports
69 failed checks against the existing bootstrap Terraform.

Stage 2 must remain blocked until:

- The management account bootstrap role and exact OIDC trust are configured.
- The 69 bootstrap Checkov failures are remediated or explicitly exception-managed.
- The protected `bootstrap-production` environment is configured.
- GitHub and AWS operational prerequisites complete the bootstrap plan/apply test.

## B. File Integrity Report

| File | Purpose | Result |
|---|---|---|
| `.github/workflows/terraform-pr-validation.yml` | PR format, init, validate, policy JSON, and Checkov gate | Present and corrected |
| `.github/workflows/reusable-terraform.yml` | Shared static Terraform validation workflow | Present |
| `.github/workflows/bootstrap.yml` | Greenfield bootstrap plan/apply workflow | Present and corrected |
| `.checkov.yaml` | Checkov configuration | Present; `soft-fail: false` |
| `docs/CHECKOV-EXCEPTIONS.md` | Exception and blocking policy | Present and corrected |
| `docs/CI-CD-BOOTSTRAP-RUNBOOK.md` | Initial AWS and GitHub bootstrap operations | Present and corrected |
| `README.md` | Adds bootstrap runbook link | Minimal documentation update |
| Existing `scripts/*.sh` | Manual bootstrap/deployment interfaces | Present and unchanged |
| Existing Terraform roots/modules | Infrastructure source of truth | Not modified by Stage 1.1 |

No accidental directories or filenames containing spaces remain in the new CI/CD file
paths. The workflow files are in `.github/workflows/`, and `.checkov.yaml` is at the
repository root.

## C. Workflow Validation Report

| Workflow | Validation |
|---|---|
| `terraform-pr-validation.yml` | Actionlint pass; YAML parse pass; no AWS permissions |
| `reusable-terraform.yml` | Actionlint pass; YAML parse pass; explicit root input |
| `bootstrap.yml` | Actionlint pass; YAML parse pass; workflow_dispatch only |

Key corrections:

- Removed the invalid `--soft-fail false` Checkov CLI argument.
- Removed severity-dependent `--hard-fail-on` filtering because this pinned Checkov
  reports unknown severity for the existing findings.
- Changed the bootstrap gate to fail on any failed Checkov check unless an explicit,
  scoped exception is used.
- Changed the saved plan location to `bootstrap/tfplan`.
- Added plan metadata for commit SHA and workflow run ID verification.
- Removed the extra plan environment approval, leaving protected approval on the
  `bootstrap-production` apply environment.

Residual GitHub limitations:

- Third-party actions use GitHub major-version tags rather than immutable commit SHAs.
- The workflow has not yet been executed in GitHub Actions, so service-specific runner
  behavior and artifact extraction layout cannot be proven in this environment.

## D. AWS OIDC Security Report

The workflow uses `id-token: write` only in `bootstrap.yml`; pull-request and reusable
validation workflows have read-only repository permissions.

The bootstrap workflow:

- Uses `aws-actions/configure-aws-credentials`.
- Requests short-lived credentials.
- Verifies `sts:GetCallerIdentity` account ID.
- Has no static AWS access-key variables or secret values.
- Uses a secret only for the bootstrap role ARN.
- Uses exact account checks before bootstrap plan and apply.

The initial trust is an administrator-owned prerequisite. The runbook now documents
two exact GitHub subject claims:

- `repo:<OWNER>/<REPOSITORY>:ref:refs/heads/main`
- `repo:<OWNER>/<REPOSITORY>:environment:bootstrap-production`

Wildcard OIDC subjects are prohibited.

Remaining IAM work:

- The exact AWS management role policy is not defined in this repository and must be
  approved by an administrator.
- The bootstrap role must receive only the existing bootstrap operations and necessary
  state/execution-role transition permissions.
- The role ARN must be stored as a GitHub secret and account configuration variables
  must be set.

No AWS IAM or OIDC resources were created or modified.

## E. Terraform Plan Integrity Report

The plan lifecycle is:

1. Generate `bootstrap/tfplan` before approval.
2. Upload the plan and plan metadata with Checkov evidence.
3. Require approval on the `bootstrap-production` apply environment.
4. Download the artifact in the apply job.
5. Verify the commit SHA and workflow-run ID metadata.
6. Verify the plan file exists.
7. Apply only `bootstrap/tfplan`.

Artifact integrity is limited by GitHub Actions controls and plan artifact access.
GitHub artifact storage does not make sensitive plan values encrypted for user viewing.
The plan may contain account IDs, emails, role ARNs, and infrastructure values. Access
must remain limited to repository-administrators and approved deployment users.

Residual risk:

- Artifact extraction layout should be validated by one GitHub Actions workflow run.
- A workflow rerun or unrelated workflow should not be able to replace this run's
  artifact because metadata includes the run ID and SHA.

## F. Terraform State Compatibility Report

The workflow reuses the existing bootstrap root and existing S3 backend configuration:

- Bootstrap state key: `bootstrap/terraform.tfstate`
- Environment state buckets and keys remain those produced by bootstrap outputs.
- `scripts/configure-backends.sh` remains the backend generator.
- S3/KMS state settings and the existing lock configuration remain unchanged.
- No duplicate state bucket or alternate environment state key is introduced.

The bootstrap apply migrates local state to the S3 backend after applying the saved
plan. The existing script behavior is compatible in principle, but live migration
should be tested on a throwaway/bootstrap-approved environment before a real apply.

Terraform state locking remains the shared coordination mechanism for manual and
automated Terraform operations. GitHub concurrency only supplements it.

Safe manual/automated switching:

1. Stop and wait for active local or GitHub applies.
2. Verify the lock/table or wait for lock timeout.
3. Refresh state with `terraform init -reconfigure` or the repository instructions.
4. Run `terraform plan` before any apply.
5. Do not run local and CI apply concurrently.

No state migration or AWS state access was performed during verification.

## G. Checkov Security Report

### Validation

The pinned Checkov 3.2.474 scan of `bootstrap/` reported:

- 158 passed checks.
- 69 failed checks.
- 0 skipped checks.
- 0 parsing errors.
- 68 resources.
- Exit status `1` when no severity filtering is used.

The failed checks include DynamoDB, S3, KMS, and access-control controls. Full JSON
and CLI evidence was generated during local verification.

### Enforcement

Checkov is present in:

- `terraform-pr-validation.yml`
- `bootstrap.yml` validation
- `reusable-terraform.yml`

The workflow gate now blocks any failed check. The previous severity-filter approach
was removed because the pinned Checkov release marked all 69 bootstrap failures as
`UNKNOWN`.

No blanket suppression or permanent soft-fail is configured. Any future exception
must be resource-scoped and documented with owner, ticket, justification,
compensating control, and expiry.

## H. Manual Deployment Compatibility Report

| Script | Present | Stage 1.1 status |
|---|---|---|
| `scripts/bootstrap-state.sh` | Yes | Unchanged |
| `scripts/deploy-environment.sh` | Yes | Unchanged |
| `scripts/deploy-all.sh` | Yes | Unchanged |
| `scripts/validate-landing-zone.sh` | Yes | Unchanged |
| `scripts/configure-backends.sh` | Yes | Unchanged |

No Terraform root, module, environment, provider, backend, variable, or output file
was changed by Stage 1.1. Existing manual scripts therefore remain the same
interfaces to the existing Terraform infrastructure.

CI/CD backend and state conventions do not create a second state architecture.

## I. Validation Results

| Test | Result | Evidence |
|---|---|---|
| Workflow YAML parsing | Passed | Ruby Psych parsed all workflow and `.checkov.yaml` files |
| actionlint | Passed | No diagnostics |
| Terraform formatting | Passed | `terraform fmt -check -recursive bootstrap` |
| Terraform initialization | Passed | Terraform 1.10.5 initialized the bootstrap provider |
| Terraform validation | Passed | `Success! The configuration is valid.` |
| Checkov CLI with pinned version | Executed | 158 passed, 69 failed, exit status 1 |
| Script integrity | Passed | All five referenced scripts exist |
| AWS/OIDC live test | Not executed | No AWS account credentials or admin setup |
| Terraform plan/apply | Not executed | Explicitly prohibited by task |
| GitHub-hosted workflow run | Not executed | Requires repository/AWS prerequisites |

Terraform 1.10.5 and Checkov 3.2.474 were downloaded into temporary local validation
paths. A temporary Terraform lock file created during validation was removed.

## J. Issues and Remediation

| Severity | Issue | Remediation |
|---|---|---|
| Critical | Plan output path did not match apply-job artifact path | Corrected to `bootstrap/tfplan` and matching download/apply paths |
| Critical | Checkov CLI used invalid `--soft-fail false` syntax | Removed invalid argument |
| Critical | Severity filtering could allow UNKNOWN findings | Removed severity filtering; any failed check blocks |
| High | Apply plan integrity lacked commit/run verification | Added plan metadata and apply verification |
| High | Bootstrap plan lacked an Organization preflight | Added AWS Organizations existing-organization precheck |
| Medium | Runbook mentioned a plan environment no longer used | Updated runbook to protect only `bootstrap-production` |
| Medium | Initial OIDC trust details were not operational | Added exact trust example and exact subject values |
| Medium | Third-party actions were only major-tag pinned | Remaining residual risk; immutable SHA pinning requires a controlled dependency update |

## K. Remaining Prerequisites

The following require an authorized administrator:

- AWS management account and no-existing-Organization confirmation.
- GitHub OIDC provider creation.
- `LandingZoneBootstrapRole` creation and exact trust policy.
- Least-privilege role policy approval.
- GitHub Variables and Secrets configuration.
- Protected `bootstrap-production` environment and approvers.
- Resolution or formal exception approval for the 69 bootstrap Checkov findings.
- A GitHub-hosted workflow run to test plan artifact extraction and OIDC.

No AWS resources or Terraform plans requiring live credentials were executed.

## L. Stage 2 Readiness Decision

**Do not start Stage 2.**

Stage 1.1 security verification identified existing Checkov findings that would stop
bootstrap deployment and a real plan/apply test is still a prerequisite. The workflow
files and state/documentation conventions are compatible, but the environment is not
ready for production automation until AWS trust and Checkov baseline prerequisites
are resolved.

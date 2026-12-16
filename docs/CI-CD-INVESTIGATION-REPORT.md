# Investigation Report: Terraform AWS Landing Zone CI/CD and Checkov Automation

## Status

This is a read-only investigation report. No AWS resources were created and no Terraform
apply, pipeline implementation, or repository infrastructure change was made. The
recommendations below require approval before implementation.

## Executive Summary

The proposed architecture is technically achievable, but it should be phased. The
repository already contains substantial reusable foundations:

- A guarded greenfield AWS Organizations bootstrap.
- Nine isolated environment roots.
- Separate environment state buckets, KMS keys, state-access roles, and provider
  execution roles.
- OIDC/GitHub Actions role modules.
- Cross-account deployment-role support.
- Break-glass monitoring, Config, Identity Center, security, networking, logging,
  and workload modules.
- Local approval-gated deployment scripts.

It does not currently contain GitHub Actions workflows or Checkov integration. The
existing bootstrap is also explicitly greenfield and cannot adopt an existing AWS
Organization or existing accounts safely.

The recommended first implementation stage is CI/CD bootstrap automation with a
separate manual trust bootstrap. An authorized administrator must establish the
initial AWS trust and permissions; a pipeline can then perform repeatable Organization
and environment operations using GitHub OIDC and short-lived credentials.

## A. Existing Architecture Assessment

### A.1 Repository roots

The repository has:

- `bootstrap/` for Organization and initial state infrastructure.
- `bootstrap/execution-role/` for creating an environment execution role in a target
  account.
- `bootstrap/execution-role-outputs/` for reading execution-role output state.
- `environments/{management,security,log-archive,network,shared-services,sandbox,workload-dev,workload-stage,workload-prod}/`
  as separate Terraform roots.
- `modules/` for reusable infrastructure components.
- `scripts/` for bootstrap, backend generation, validation, and local deployment.
- `policies/` for baseline and optional environment SCP examples.
- `docs/` for the runbook and CIDR governance.

### A.2 Bootstrap root

The bootstrap root creates:

- An AWS Organization in `feature_set = "ALL"`.
- Service access principals for CloudTrail, Config, GuardDuty, Security Hub, and SSO.
- Four OUs: Security, Infrastructure, Workloads-Prod, Workloads-NonProd, and Sandbox.
- Eight member accounts.
- A baseline organization SCP.
- A bootstrap S3 state bucket and KMS key.
- A DynamoDB lock table.
- Nine environment S3 state buckets and nine environment KMS keys.
- Nine `TerraformStateAccess-*` IAM roles.

Relevant implementation:

- [bootstrap/main.tf](/workspaces/demo/terraform-aws-landing-zone-/bootstrap/main.tf)
- [bootstrap/output.tf](/workspaces/demo/terraform-aws-landing-zone-/bootstrap/output.tf)
- [bootstrap/variables.tf](/workspaces/demo/terraform-aws-landing-zone-/bootstrap/variables.tf)

The bootstrap uses a separate principal variable,
`state_backend_bootstrap_principal_arn`, which must be an existing management-account
role ARN. It creates the temporary broad trust and later supports replacement with
one exact deployer principal per environment.

### A.3 Environment roots

Every environment root uses:

- Terraform `>= 1.10`.
- AWS provider `5.100.0`.
- An S3 backend configured by `backend.hcl`.
- `allowed_account_ids` to prevent execution in the wrong account.
- `assume_role.role_arn` from `terraform_role_arn`.

This is a provider-level cross-account pattern rather than provider aliases. It is
adequate for each account-specific root.

The environment responsibilities are:

| Environment | Existing responsibility |
|---|---|
| Management | Delegated admins, Organization CloudTrail, management GuardDuty/Security Hub, Config, IAM Identity Center |
| Security | Security alerts and event rules, Config, delegated security resources |
| Log Archive | CloudTrail S3/KMS/log archive storage and access-log storage |
| Network | Inspection VPC, Firewall, TGW, routes, NACLs, firewall logging |
| Shared Services | Shared VPC/services, AD, private DNS, TGW, GitHub OIDC, pipeline roles |
| Workload Dev | Development workload module, TGW spoke, Config |
| Workload Stage | Staging workload module, TGW spoke, Config |
| Workload Prod | Production workload module, TGW spoke, Config |
| Sandbox | Sandbox workload module, TGW spoke, Config |

### A.4 IAM trust model

The repository implements a useful two-part trust model:

1. A GitHub OIDC role may assume exact target deployment roles.
2. A target account deployment role trusts the pipeline role and contains its
   environment permissions.
3. Terraform separately assumes a matching `TerraformStateAccess-*` role for backend
   access.

The existing implementations are:

- [modules/github-actions/main.tf](/workspaces/demo/terraform-aws-landing-zone-/modules/github-actions/main.tf)
- [modules/cross-account-deployment-role/main.tf](/workspaces/demo/terraform-aws-landing-zone-/modules/cross-account-deployment-role/main.tf)
- [bootstrap/execution-role/main.tf](/workspaces/demo/terraform-aws-landing-zone-/bootstrap/execution-role/main.tf)

The GitHub module rejects wildcard OIDC subjects and allows only exact subject claims.
The cross-account module trusts one pipeline role ARN and is suitable for least-privilege
expansion.

### A.5 State architecture

The bootstrap creates:

- One bootstrap state bucket for the bootstrap root.
- Nine environment buckets named from the prefix, management account ID, and environment.
- Nine environment keys named `<environment>/terraform.tfstate`.
- Nine dedicated state-access roles.
- Per-environment KMS keys.
- S3 lockfiles through `use_lockfile = true`.

The environment backend generator creates local ignored `backend.hcl` files with
bucket, region, key, KMS key, account-ID, lockfile, and state-role settings. It
refuses to overwrite unrecognized existing backend files.

The implementation matches modern Terraform S3 backend state locking and isolation,
though DynamoDB also remains in the bootstrap root for backward compatibility. HashiCorp
states that S3 locking is supported via `use_lockfile`, while DynamoDB locking is
deprecated: https://developer.hashicorp.com/terraform/language/backend/s3

### A.6 Existing CI/CD and validation

No `.github/workflows/` directory or GitHub Actions workflow is present.

The repository has shell-based local controls:

- `bootstrap-state.sh` creates and displays a plan and requires `APPLY BOOTSTRAP`.
- `deploy-environment.sh` applies only the saved plan after environment-specific approval.
- `deploy-all.sh` performs no dependency resolution and is unsuitable for a controlled
  first rollout.
- `validate-landing-zone.sh` checks formatting, init/validate for roots, and JSON syntax.

There is no Checkov configuration or Checkov CI step.

### A.7 Gaps and tight coupling

1. Organization bootstrap cannot run against an existing Organization.
2. Execution-role setup is split across separate local roots/workspaces.
3. Bootstrap state trust is temporary and must be finalized manually.
4. Environment values are heavily placeholder-dependent.
5. Network spoke attachments are two-phase and depend on outputs from spoke roots.
6. Shared Services must exist before OIDC pipeline roles can be created in a self-hosted
   GitHub workflow model.
7. The Shared Services OIDC provider resource can conflict with an externally existing
   provider.
8. Log Archive must be provisioned before the Management CloudTrail configuration.
9. Identity Center, Entra/AD synchronization, and account assignments require manual
   external configuration.
10. DynamoDB locking remains in the bootstrap state and has a deprecation risk.
11. The management account remains a general control-plane for state and organization
    operations; this is documented as a limitation.

## B. Feasibility Assessment

| Capability | Classification | Assessment |
|---|---|---|
| GitHub Actions OIDC | Fully feasible | Existing GitHub OIDC module and exact subject restrictions can be reused |
| Initial bootstrap pipeline | Feasible with additional configuration | Initial OIDC provider and role cannot be created from a pipeline without bootstrap AWS trust |
| Organization/account pipeline | Feasible with additional configuration | Existing Terraform resources can be moved to an independent root after adopting existing-organization guards |
| Existing Organization support | Requires architectural changes | Current bootstrap must remain greenfield; add explicit import/adoption tooling or a separate management-only root |
| Independent environment pipelines | Fully feasible | Existing nine roots and state isolation support separate workflows |
| Execution-role automation | Feasible with additional configuration | Need scoped role policies, cross-account assumptions, and pipeline-specific state permissions |
| Remote-state automation | Fully feasible | Existing backend and state-role resources can support pipeline authentication |
| Checkov deployment gate | Fully feasible | Add to each PR and apply workflow; no new AWS resources are required |
| Identity Center/Entra automation | Requires architectural changes | External source setup and synchronized IDs cannot be fully automated by Terraform alone |
| Dedicated state-account architecture | Requires architectural changes | State is intentionally in the management account today |
| Continuous workload deployment | Feasible with additional configuration | Execution and pipeline roles need workload-specific least-privilege policies |
| Single-command complete rollout | Not recommended | Dependencies and AWS account provisioning require phased, verification-gated deployment |

## C. Proposed Target Architecture

```mermaid
flowchart LR
    Repo[Git repository] --> PR[Pull request validation]
    Repo --> BootstrapWF[Bootstrap workflow]
    Repo --> OrgWF[Organization workflow]
    Repo --> PhaseWF[Independent phase workflows]

    PR --> Format[Terraform format]
    PR --> Validate[Terraform validate]
    PR --> Checkov[Checkov scan]
    PR --> Plan[Terraform plan]

    BootstrapWF --> OIDC[GitHub OIDC provider]
    OIDC --> STS[AWS STS short-lived credentials]
    STS --> BootstrapRole[Initial bootstrap or least-privilege role]
    BootstrapRole --> State[Bootstrap S3 state + KMS]
    BootstrapRole --> Org[AWS Organizations/OUs/accounts]
    BootstrapRole --> ExecRoles[Execution roles]
    BootstrapRole --> StateRoles[State access roles]

    PhaseWF --> PhaseState[Phase-specific S3 state + KMS]
    PhaseState --> StateRole[Dedicated state role]
    PhaseWF --> ExecRole[Dedicated account execution role]
    ExecRole --> Accounts[Member accounts]

    Checkov --> Approval[Environment approval]
    Approval --> Apply[Saved-plan apply]
```

AWS/OIDC trust:

```text
GitHub Actions workflow
  -> GitHub OIDC token
  -> IAM OIDC provider
  -> exact pipeline role trust
  -> AssumeRole
  -> environment state role for backend access
  -> AssumeRole
  -> environment TerraformExecutionRole
  -> account resources
```

Identifiers such as account IDs and role ARNs are configuration. GitHub OIDC
configuration establishes trust but does not itself grant AWS credentials. IAM
identity-based and trust policies determine actual access.

## D. Proposed Repository Structure

Retain the current structure and add only the automation surfaces:

```text
.github/workflows/
  terraform-pr.yml
  bootstrap.yml
  organization.yml
  environment.yml
  checkov.yml

bootstrap/
  # Existing greenfield and execution-role roots

organization/
  # Recommended new root for existing-Organization adoption
  main.tf
  variables.tf
  imports.tf
  terraform.tfvars.example
  backend.hcl.example

environments/
  # Existing account-specific roots

policies/
  checkov/
  .checkov.yaml
  suppressions/ # reviewed exception metadata

docs/
  CI-CD-INVESTIGATION-REPORT.md
  # Existing runbooks

scripts/
  # Add report-only or validation-only helpers where useful
```

Configuration should live in:

- GitHub Environment variables for non-sensitive account IDs and regions.
- GitHub Environment secrets or secret-manager references for sensitive values.
- Separate backend configuration per root.
- Reviewed tfvars in approved secret/configuration stores or injected variables.
- No credentials or generated backend files in Git.

## E. Pipeline Execution Sequence

1. Administrator manually installs/verifies the GitHub OIDC provider and bootstrap role,
   or a tightly controlled bootstrap workflow receives short-lived credentials from an
   existing break-glass identity.
2. Bootstrap pipeline creates or verifies backend state and state/execution roles.
3. Organization pipeline creates or manages the Organization, OUs, accounts, and approved
   policies.
4. Execution-role root creates account-specific `TerraformExecutionRole` roles.
5. Log Archive pipeline creates CloudTrail storage.
6. Management pipeline establishes the organization trail and delegated administrators.
7. Security pipeline establishes GuardDuty, Security Hub, SNS, and Config aggregation.
8. Network pipeline establishes TGW and inspection VPC.
9. Shared Services pipeline establishes shared infrastructure and GitHub pipeline roles.
10. Identity pipeline configures Identity Center only after external directory
    synchronization and policy review.
11. Workload pipelines deploy dev, stage, prod, and sandbox roots independently.
12. Network pipeline is reapplied after spoke attachment outputs and CIDRs are known.
13. Final bootstrap trust update replaces the broad bootstrap trust with exact role ARNs.

For an existing Organization, do not use [scripts/bootstrap-state.sh](/workspaces/demo/terraform-aws-landing-zone-/scripts/bootstrap-state.sh).
Use a separate adoption/import root with preflight checks and no organization recreation.

## F. IAM and Authentication Architecture

GitHub OIDC is appropriate for GitHub Actions. AWS IAM OIDC federation provides temporary
credentials and avoids stored AWS access keys. AWS requires a trust policy with an exact
audience and, for GitHub, an exact `sub` claim. The repository's GitHub role module already
rejects wildcard subjects.

Official references:

- [AWS IAM OIDC identity providers](https://docs.aws.amazon.com/IAM/latest/UserGuide/id_roles_providers_create_oidc.html)
- [GitHub OIDC with AWS](https://docs.github.com/en/actions/how-tos/secure-your-work/security-harden-deployments/oidc-in-aws)

Initial operations:

- An authorized administrator must confirm the management account and Organization state.
- The administrator or a separately approved break-glass role must create the initial
  OIDC provider and bootstrap role.
- The bootstrap role must have only approved resource creation permissions and explicit
  assume-role rights needed for execution-role setup.
- No root access key, static AWS secret key, or permanent pipeline credential should be
  stored.

After bootstrap:

- Pipeline roles should assume only exact account execution roles.
- Execution roles should contain only the actions/resources needed by their root.
- State pipeline roles should assume only their matching state role.
- Production should require a protected GitHub Environment and approver.

## G. Terraform State Strategy

Retain the bootstrap state separately from all environment states.

Recommended state organization:

| State | Storage | Trust |
|---|---|---|
| Bootstrap | Bootstrap S3 bucket and KMS key | Initial bootstrap role, then controlled automation role |
| Organization/adoption | Dedicated organization state bucket | Organization-pipeline role only |
| Management | Existing management environment bucket | Management pipeline role + management execution role |
| Security | Security environment bucket | Security pipeline role + security execution role |
| Log Archive | Log-archive environment bucket | Log-archive pipeline role + log-archive execution role |
| Network | Network environment bucket | Network pipeline role + network execution role |
| Shared Services | Shared-services environment bucket | Shared-services pipeline role + shared-services execution role |
| Workload/Environment states | Existing dedicated buckets | One exact role per environment |

Requirements:

- Use S3 state locking and KMS encryption.
- Enable bucket versioning and public-access blocks.
- Retain lifecycle and recovery procedures.
- Use separate KMS keys and roles where practical.
- Use a dedicated state account when a stricter account-level boundary is justified.
- Prevent one pipeline identity from listing or changing unrelated keys.
- Do not store plan files containing sensitive values after apply.
- Preserve state migration and rollback runbooks.

## H. Checkov Security Strategy

Checkov must be part of pull-request validation and deployment validation for every
Terraform root.

Recommended gate:

```yaml
steps:
  - terraform fmt -check -recursive
  - terraform init -backend=false
  - terraform validate
  - checkov -d "$TARGET_ROOT" --framework terraform --output cli --output json
  - terraform plan -out=tfplan
  - retain and review the plan
  - approved apply using tfplan
```

Policy:

- Block high and critical findings by default.
- Block medium findings that represent direct exposure, public access, missing
  encryption, privilege escalation, or absent audit controls.
- Low findings may block only when repeated or policy defines a required baseline.
- Document justified exceptions with owner, expiry, compensating control, and ticket.
- Use Checkov suppressions only in scoped Terraform locations or a governed configuration.
  Do not add repository-wide suppressions.
- Test custom policy failures in the PR pipeline.
- Upload CLI and JSON reports as workflow artifacts with retention and access controls.
- Pin Checkov and Python/tool versions.
- Re-run scan on a merge to protected branches and before apply.
- Do not make `--soft-fail` a permanent bypass.

Because the repository does not include a Checkov configuration, policy severity and
exceptions require a governance decision before implementation.

## I. Risks and Limitations

### AWS and account limits

- New AWS account creation is asynchronous and subject to Organizations quotas.
- Account email addresses must be unique and controlled.
- AWS Organizations cannot be recreated over an existing Organization.
- Account contacts, root MFA, alternate contacts, IAM Identity Center, and SSO source
  configuration remain governance prerequisites.
- Organization Trail, GuardDuty, Security Hub, and Config behave by Region and require
  verification in every approved Region.
- AWS service-linked and delegated-administrator setup may require console/API
  initialization.

### Terraform and state

- `aws_organizations_account` state can be destructive if an account is removed or
  recreated accidentally.
- Plan review must explicitly cover account and IAM deletions.
- State migration is a separate operational step.
- State contains sensitive values even when inputs are secret-injected.
- Separate KMS keys do not fully isolate state from management-account administrators.
- DynamoDB state locking is deprecated in the S3 backend; future implementation should
  standardize on S3 lockfiles.

### IAM and pipelines

- A pipeline role may have broad capabilities if trust is not limited by exact subject.
- A deployment role may be too broad if its permissions policy is placeholder-based.
- Backend access and provider execution are separate authorization boundaries.
- Execution-role policies require `iam:PassRole` only where scoped and required.
- Initial bootstrap credentials still represent a high-impact trust.

### Deployment and circular dependencies

- Organization bootstrap precedes execution roles.
- Log Archive precedes Management CloudTrail.
- Management establishes delegated administrators before Security/Config settings.
- Network precedes spoke routes and attachments.
- Shared Services OIDC and pipeline roles precede OIDC pipeline deployment.
- Workload deployment should follow execution-role and state-role trust setup.
- TGW attachments require an iterative network/spoke cycle.
- Identity Center requires externally synchronized group IDs.

### Operational risks

- `deploy-all.sh` does not resolve dependency sequencing.
- Lost state or accidentally disabled bucket/KMS protections can block recovery.
- Unreviewed SCP changes can restrict or block deployment identities.
- Checkov suppressions can become permanent bypasses.
- Plan artifacts and Terraform state require retention and access controls.

## J. Implementation Roadmap

### Stage 1: Investigation and governance baseline

Objective: approve architecture, accounts, trust boundaries, and scan policy.

Likely files: this report, runbooks, Checkov policy config, environment inventory.

Prerequisites: management account inventory, Region decisions, account owners, approved
emails, approvers, existing Organization decision.

Dependencies: none.

Outputs: architecture decision record, role/state matrix, Checkov policy.

Validation: every proposed pipeline, account, role, and state has a named owner and
protected branch/environment.

Security considerations: no implementation credentials or resources.

### Stage 2: Bootstrap trust and state automation

Objective: establish GitHub OIDC and an initial least-privilege bootstrap role.

Likely files: bootstrap workflow, OIDC trust variables, bootstrap IAM policy,
`.github/workflows/`, pinned tool versions.

Prerequisites: authorized administrator, management account ID, OIDC provider bootstrap,
reviewed role permissions.

Dependencies: Stage 1.

Outputs: short-lived pipeline identity, bootstrap state, environment state buckets,
state roles.

Validation: pipeline can assume only the bootstrap role, cannot access member accounts
before authorization, plan is reviewed and approval gated.

Security considerations: no static AWS keys, exact GitHub subject, protected environment,
separate bootstrap apply approval.

### Stage 3: Organization and account automation

Objective: create or safely manage Organization infrastructure.

Likely files: organization workflow/root, adoption guard/import documentation,
organization tfvars.

Prerequisites: greenfield/ existing Organization decision, account emails and quotas.

Dependencies: Stage 2.

Outputs: OUs, SCP, account IDs, organization ID.

Validation: preflight rejects existing Organization for greenfield mode and every plan
shows expected account set.

Security considerations: account creation approval, no broad account deletion, SCP
review.

### Stage 4: Execution and final state trust

Objective: create account execution roles and finalize exact state trust.

Likely files: execution-role workflow, generated role tfvars, state trust map.

Prerequisites: account IDs, pipeline role IDs, scoped permissions policies.

Dependencies: Stage 3.

Outputs: nine execution roles, exact state-role trust, pipeline assume-role policies.

Validation: each pipeline can assume only its matching execution/state roles.

Security considerations: remove temporary bootstrap state access and test denied cross-state access.

### Stage 5: Independent infrastructure pipelines

Objective: deploy each environment independently with a protected plan/apply workflow.

Likely files: reusable environment workflow, environment variables, backend configurations,
phase-specific tfvars.

Prerequisites: execution/state roles, account prerequisites, review approved CIDRs and
secrets.

Dependencies: Stage 4 and environment-specific dependency order.

Outputs: logs, security, network, shared services, and workload infrastructure.

Validation: each pipeline plan is root-scoped, approved, and applied to the correct account.

Security considerations: environment protection rules, least-privilege role, no deploy-all.

### Stage 6: Identity and final operational hardening

Objective: integrate Entra/AD and Identity Center, add monitoring, and complete go-live gates.

Likely files: identity workflow/variables, exception register, operational runbooks.

Prerequisites: Entra tenant, synchronized groups, permission-set approvals, break-glass tests.

Dependencies: Shared Services and Management deployments.

Outputs: permission sets, assignments, break-glass alerts, operational evidence.

Validation: denied and allowed access tests, notification test, audit log verification,
disaster-recovery test.

Security considerations: no broad permission sets, MFA, break-glass audit, state backup.

## K. Final Recommendation

Adopt this architecture in stages. Retain the existing Terraform roots and modules rather
than replacing them.

The first implementation stage should be **Stage 2: Bootstrap trust and state automation**
after account and governance prerequisites are approved. It should include only the
initial OIDC/bootstrap role and remote state, not Organization recreation or independent
environment deployment.

This stage comes first because it establishes:

- The pipeline authentication boundary.
- The encrypted bootstrap state.
- The execution and state trust model.
- A reusable approval pattern.

It reduces the local-laptop dependency while preserving an authorized human-controlled
AWS bootstrap. Implementation should wait for the first architecture review and explicit
approval of this report.

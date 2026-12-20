# Bootstrap the landing-zone foundation

Follow this runbook only when creating a **new AWS Organization**. The
management account already exists; this bootstrap creates the Organization,
organizational units, eight member accounts, and Terraform state infrastructure.
It does not adopt an existing Organization or import existing accounts. If the
management account is already part of an Organization, stop and follow the
existing-Organization process instead.

The sequence is:

1. Prepare and verify the management account and bootstrap credentials.
2. Configure `bootstrap/terraform.tfvars` using one existing management role.
3. Review and apply the guarded bootstrap.
4. Create execution roles and apply the environment foundations.
5. Replace temporary shared state trust with per-environment deployer roles.

Do not skip the trust-finalization step. The initial management role can access
all nine environment states; that access is a temporary bridge for a new
landing zone, not the final isolation model.

## 1. Prepare the management account and tools

1. Create or designate a dedicated AWS account to be the management account.
   Secure its root user with MFA, do not create root access keys, and set
   controlled account contacts. Bootstrap expects this account to exist before
   it runs.
2. Confirm that this account is **not already in an AWS Organization**. This
   bootstrap creates an Organization and must not be run against an existing
   one.
3. Install Terraform `>= 1.10`, AWS CLI, and `jq`. This repository pins the AWS
   provider to `5.100.0`.
4. Create or designate an IAM role in the management account for the person
   running bootstrap. Use an approved role with the reviewed permissions needed
   to create the Organization, accounts, OUs, IAM roles, S3 buckets, KMS keys,
   and the state lock table. For the later execution-role setup, it must also
   be able to assume the member accounts' `OrganizationAccountAccessRole` and
   access the bootstrap state bucket and KMS key. Do not use root credentials.
5. Configure an AWS CLI profile that assumes that management role. From the
   repository root, set the profile and verify the active account:

   ```sh
   export AWS_PROFILE="<MANAGEMENT_PROFILE>"
   aws sts get-caller-identity --query '{Account:Account,Arn:Arn}' --output table
   ```

   The `Account` value must match the management account ID you will configure
   below. Keep this profile selected for the bootstrap and initial manual
   environment applies.
6. Get the role's canonical IAM ARN. Replace the role name and profile with
   your actual values:

   ```sh
   aws iam get-role \
     --role-name "<MANAGEMENT_BOOTSTRAP_ROLE_NAME>" \
     --query 'Role.Arn' \
     --output text \
     --profile "$AWS_PROFILE"
   ```

   Use this returned IAM **role ARN** for
   `state_backend_bootstrap_principal_arn`. Do not use the assumed-role session
   ARN shown by `get-caller-identity`.

## 2. Configure the initial bootstrap values

From the repository root, make a local copy of the example:

```sh
cp bootstrap/terraform.tfvars.example bootstrap/terraform.tfvars
```

Edit `bootstrap/terraform.tfvars`. Replace the placeholders as follows:

| Variable | Value to enter |
|---|---|
| `expected_management_account_id` | The 12-digit `Account` value from `aws sts get-caller-identity`. |
| `*_account_email` | Eight unique, controlled email addresses for log archive, security, network, shared services, production, staging, development, and sandbox accounts. These accounts are created by bootstrap. |
| `state_bucket_name` | A globally unique S3 bucket name for the bootstrap Terraform state. |
| `environment_state_bucket_prefix` | A unique lowercase prefix for the nine environment state buckets. The bucket names are generated from this prefix, the management account ID, and the environment. |
| `state_backend_bootstrap_principal_arn` | The existing management IAM role ARN returned by `aws iam get-role`. |
| `use_bootstrap_state_trust` | Keep `true` for the first apply. |

Set `aws_region` if you need a region other than the default `us-east-1`.
Use an account email that you control for each new member account; AWS
Organizations requires each account email to be unique.

For this first apply, leave `state_backend_trusted_principal_arns` commented out
in the example. Those nine deployer roles do not exist yet, because their
accounts have not been created. The initial configuration uses one existing
management role as the temporary principal for all nine state roles.

The management role must also be allowed to call `sts:AssumeRole` on the nine
state roles after bootstrap creates them. If its existing permissions do not
already allow this, add a temporary IAM policy to that role after bootstrap.
The role ARNs are in the `environment_backend_configs` output; limit the
temporary policy to those ARNs and remove the broad access when you finalize
state trust in step 5.

Do not commit `bootstrap/terraform.tfvars`. It contains account identifiers and
other local configuration and is ignored by Git.

## 3. Review and run the guarded bootstrap

Run the bootstrap script from the repository root in an interactive terminal:

```sh
scripts/bootstrap-state.sh
```

The script:

1. Initializes Terraform with local state and validates the configuration.
2. Creates and displays a Terraform plan.
3. Waits for you to type `APPLY BOOTSTRAP`.
4. Applies the plan, creates the Organization and member accounts, creates the
   bootstrap and environment state resources, and migrates bootstrap state to
   the new encrypted S3 backend.
5. Generates the ignored environment backend files under
   `environments/<name>/backend.hcl`.

Read the complete plan before approving it. Do not type the approval phrase if
the plan shows unexpected account or Organization creation. Account creation
can take time and may incur AWS service charges.

The script requires a terminal and the active AWS profile must be in the
management account. It is an initial-creation script: **do not run it again to
update the state trust or against an existing Organization.**

## 4. Check bootstrap outputs and generated backends

After the script succeeds, inspect the outputs:

```sh
terraform -chdir=bootstrap output
terraform -chdir=bootstrap output -json environment_backend_configs | jq .
```

The first command displays account IDs and state-resource outputs. The second
shows each environment's bucket, state key, KMS key, and state-access role ARN.
Save required IDs and ARNs only in an approved inventory; do not commit outputs,
state files, generated backend files, or credentials.

The script generates the nine backend files. You can list them with:

```sh
find environments -name backend.hcl -print
```

These files are ignored by Git and should not be hand-edited. During this
initial phase, the active management role is trusted by every
`TerraformStateAccess-*` role. Make sure that role has `sts:AssumeRole`
permission to those roles; the trust policy created by bootstrap and the
permission on the caller role are both required.

If the management bootstrap role does not already have `sts:AssumeRole`
permission to these state roles, add a temporary inline policy after bootstrap.
The role names below are the exact names this Terraform root creates. Replace
the account ID and role name, then run:

```sh
cat > /tmp/landing-zone-initial-state-access.json <<'JSON'
{
  "Version": "2012-10-17",
  "Statement": [{
    "Effect": "Allow",
    "Action": "sts:AssumeRole",
    "Resource": [
      "arn:aws:iam::<MANAGEMENT_ACCOUNT_ID>:role/TerraformStateAccess-management",
      "arn:aws:iam::<MANAGEMENT_ACCOUNT_ID>:role/TerraformStateAccess-security",
      "arn:aws:iam::<MANAGEMENT_ACCOUNT_ID>:role/TerraformStateAccess-logarchive",
      "arn:aws:iam::<MANAGEMENT_ACCOUNT_ID>:role/TerraformStateAccess-network",
      "arn:aws:iam::<MANAGEMENT_ACCOUNT_ID>:role/TerraformStateAccess-sharedservices",
      "arn:aws:iam::<MANAGEMENT_ACCOUNT_ID>:role/TerraformStateAccess-workloaddev",
      "arn:aws:iam::<MANAGEMENT_ACCOUNT_ID>:role/TerraformStateAccess-workloadstage",
      "arn:aws:iam::<MANAGEMENT_ACCOUNT_ID>:role/TerraformStateAccess-workloadprod",
      "arn:aws:iam::<MANAGEMENT_ACCOUNT_ID>:role/TerraformStateAccess-sandbox"
    ]
  }]
}
JSON

aws iam put-role-policy \
  --role-name "<MANAGEMENT_BOOTSTRAP_ROLE_NAME>" \
  --policy-name "LandingZoneInitialStateAccess" \
  --policy-document file:///tmp/landing-zone-initial-state-access.json \
  --profile "$AWS_PROFILE"
```

`--role-name` takes the IAM role's name, not its ARN. This permission is
temporary; step 7 describes replacing it with one matching state role per
deployer.

## 5. Create execution roles and apply initial environments

Environment providers use a `TerraformExecutionRole` in the target account;
these roles are created after the member accounts exist. For the first manual
deployment, have each execution role trust the management bootstrap role.
This lets you deploy before the Shared Services GitHub OIDC pipeline roles
exist.

1. Copy the execution-role backend example and fill it with the bootstrap
   outputs:

   ```sh
   cp bootstrap/execution-role/backend.hcl.example \
     bootstrap/execution-role/backend.hcl
   ```

   Set its bucket, region, KMS key ARN, management account ID, and lock table
   name from the bootstrap outputs. Keep this file local; it is ignored by Git.
2. Copy the execution-role variables example for each account. For example:

   ```sh
   cp bootstrap/execution-role/terraform.tfvars.example \
     bootstrap/execution-role/sandbox.tfvars
   ```

   In each local file set `environment_name`, the account ID from the bootstrap
   outputs, `bootstrap_role_arn`, `trusted_pipeline_role_arn`, and a reviewed
   `permissions_policy_json`. For new member accounts,
   `OrganizationAccountAccessRole` is normally the initial `bootstrap_role_arn`.
   For management, use an existing authorized management role; that account
   does not have `OrganizationAccountAccessRole`.
3. For this initial deployment, set `trusted_pipeline_role_arn` to the
   management bootstrap role ARN. Use a distinct Terraform workspace and
   tfvars file for each environment:

   ```sh
   terraform -chdir=bootstrap/execution-role init \
     -backend-config=backend.hcl
   terraform -chdir=bootstrap/execution-role workspace new sandbox
   terraform -chdir=bootstrap/execution-role apply \
     -var-file=sandbox.tfvars
   terraform -chdir=bootstrap/execution-role output -raw terraform_role_arn
   ```

   Repeat with the matching workspace and tfvars file for each account. If a
   workspace already exists, select it instead of creating it:

   ```sh
   terraform -chdir=bootstrap/execution-role workspace select sandbox
   ```

   Review the permissions policy carefully. Do not use a broad policy as a
   permanent deployment policy.
4. In each environment's local `terraform.tfvars`, set `terraform_role_arn` to
   that account's execution-role output. Configure the remaining environment
   inputs from the corresponding `terraform.tfvars.example`.
5. Apply the environment roots from the management bootstrap profile. The
   generated backend uses the environment's state role, while the provider
   separately assumes that environment's `TerraformExecutionRole`. Follow the
   apply order and service prerequisites in the
   [self-managed landing-zone runbook](../docs/SELF-MANAGED-LANDING-ZONE-RUNBOOK.md).

For example, after configuring the network environment's local inputs:

```sh
terraform -chdir=environments/network init -backend-config=backend.hcl
terraform -chdir=environments/network plan
terraform -chdir=environments/network apply
```

Always inspect the plan before applying. `terraform plan` requires AWS
credentials and the generated remote backend; `terraform validate` alone does
not prove that the AWS configuration is ready to deploy.

## 6. Create environment deployer roles

After initial environment setup, create one distinct deployer role for each
environment that will run Terraform. The deployer is the identity that
initializes the environment's backend. For GitHub Actions, configure separate
pipeline roles in Shared Services and read their ARNs with:

```sh
terraform -chdir=environments/shared-services output -json \
  github_actions_pipeline_role_arns | jq .
```

Update each environment's `TerraformExecutionRole` to trust its exact pipeline
role, and grant that pipeline role permission to assume only its matching
execution role. Also grant each deployer `sts:AssumeRole` permission to only
its matching state-access role. Both sides of state access must be configured:

* The state-access role trust policy must trust that environment's deployer.
* The deployer role's permissions policy must allow `sts:AssumeRole` on that
  state-access role.

For example, the security deployer must have an identity policy allowing
`sts:AssumeRole` on
`arn:aws:iam::<MANAGEMENT_ACCOUNT_ID>:role/TerraformStateAccess-security`.
Do not grant all final deployer roles access to all nine state roles.

## 7. Replace temporary state trust with per-environment trust

Do this after all nine actual deployer roles exist and have been tested. Open
`bootstrap/terraform.tfvars` and set `use_bootstrap_state_trust` to `false`.
Uncomment and fill the complete map using the role ARNs that will actually
initialize each environment's backend:

```hcl
use_bootstrap_state_trust = false

state_backend_trusted_principal_arns = {
  management      = "<MANAGEMENT_DEPLOYER_ROLE_ARN>"
  security        = "<SECURITY_DEPLOYER_ROLE_ARN>"
  log-archive     = "<LOG_ARCHIVE_DEPLOYER_ROLE_ARN>"
  network         = "<NETWORK_DEPLOYER_ROLE_ARN>"
  shared-services = "<SHARED_SERVICES_DEPLOYER_ROLE_ARN>"
  workload-dev    = "<DEV_DEPLOYER_ROLE_ARN>"
  workload-stage  = "<STAGE_DEPLOYER_ROLE_ARN>"
  workload-prod   = "<PROD_DEPLOYER_ROLE_ARN>"
  sandbox         = "<SANDBOX_DEPLOYER_ROLE_ARN>"
}
```

The nine ARNs must be valid and distinct. The role for `security`, for example,
must be the role that runs Terraform for the security environment—not the
`TerraformStateAccess-security` role itself.

Keep the management profile selected. The bootstrap root was migrated to its
remote backend by the initial script, so update that existing root state with:

```sh
terraform -chdir=bootstrap plan
```

Inspect the plan: at this stage, it should change the trusted principals on the
nine state roles, not recreate the Organization, accounts, buckets, or keys.
If the plan is unexpected, stop. Apply only after reviewing:

```sh
terraform -chdir=bootstrap apply
```

Then remove the temporary permission that let the management bootstrap role
assume all nine state roles. Each final deployer should retain permission only
for its own state role. Do not rerun `scripts/bootstrap-state.sh` for this
update.

## Troubleshooting and safety checks

* **The provider reports the wrong account:** check
  `aws sts get-caller-identity` and confirm `expected_management_account_id`
  matches the active management account.
* **Terraform cannot assume a state role:** check both the state role's trust
  policy and the caller role's `sts:AssumeRole` permission. One without the
  other is insufficient.
* **Terraform cannot find a generated backend:** rerun
  `scripts/configure-backends.sh` after bootstrap has completed successfully.
* **The Organization already exists:** stop. This repository's bootstrap does
  not adopt an existing Organization or its accounts.
* **Do not commit** `terraform.tfvars`, backend files, plan files, credentials,
  or Terraform state. Terraform state can contain sensitive values.

The environment state buckets and bootstrap state bucket remain in the
management account. This design segments Terraform state by environment but
does not provide the account-level isolation of a dedicated state account.



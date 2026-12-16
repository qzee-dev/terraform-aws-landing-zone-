# Terraform execution roles

This is a Terraform-only, one-account-at-a-time bootstrap root. It uses the
existing `cross-account-deployment-role` module to create a role named
`TerraformExecutionRole`, trust one exact Shared Services GitHub Actions
pipeline role, and attach a reviewed permissions policy. It does not create an
OIDC provider or GitHub pipeline role.

## Provision roles

1. Complete the Organization bootstrap and generate environment backends. For
   a clean start, first use the management bootstrap role as
   `trusted_pipeline_role_arn` for each environment's initial
   `TerraformExecutionRole`. This lets the management operator run the initial
   environment applies before GitHub pipeline roles exist.

2. Copy `terraform.tfvars.example` to a local file for the target environment.
   Set its environment name, account ID, trusted management bootstrap role ARN,
   and reviewed permissions policy. For member accounts created by
   Organizations, `OrganizationAccountAccessRole` is normally the initial
   `bootstrap_role_arn`. For the management account, use an existing authorized
   management role; it does not have `OrganizationAccountAccessRole`.

3. Copy `backend.hcl.example` to `backend.hcl`. Fill it using the bootstrap
   outputs `state_bucket_name`, `aws_region`, `state_kms_key_arn`,
   `management_account_id`, and `lock_table_name`. The state bucket and backend
   credentials are in the management account; the AWS provider separately
   assumes `bootstrap_role_arn` in the target account.

4. Initialize this root and use a distinct Terraform workspace per account so
   each role has independent remote state:

   ```sh
   terraform -chdir=bootstrap/execution-role init \
     -backend-config=backend.hcl
   terraform -chdir=bootstrap/execution-role workspace new sandbox
   terraform -chdir=bootstrap/execution-role apply \
     -var-file=sandbox.tfvars
   terraform -chdir=bootstrap/execution-role output -raw terraform_role_arn
   ```

   Repeat with a different workspace and tfvars file for each environment.
   The management-account bootstrap role must have permission to assume each
   account's initial role and to access the bootstrap state bucket and KMS key.

5. Put the output ARN in the matching environment's local
   `terraform.tfvars`. Run initial environment roots from the management
   bootstrap identity.

6. After the Shared Services root creates the GitHub OIDC pipeline roles, update
   each execution-role tfvars file with the exact matching pipeline role ARN
   and reapply its workspace. Add the target execution-role ARN to that
   pipeline's `target_deployment_role_arns` in Shared Services. The pipeline
   identity used for each environment must also be granted `sts:AssumeRole` on
   only that environment's state access role before finalizing state trust.

7. Once all environment identities can assume their target execution and state
   roles, finalize the bootstrap state trust as described in
   `bootstrap/README.md`.

After all nine workspaces have been applied, use
`bootstrap/execution-role-outputs` to display every ARN together as Terraform
outputs.

Do not use a broad policy as a permanent deployment policy. Scope actions and
resources to the selected environment's Terraform resources, including
`iam:PassRole` only for specific roles where required. The role-creation
provider checks `target_account_id` to prevent creating a role in the wrong
account.

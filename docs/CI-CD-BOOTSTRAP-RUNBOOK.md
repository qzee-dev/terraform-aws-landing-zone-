# GitHub Actions Bootstrap Runbook

This runbook documents Stage 1 of the CI/CD integration. It does not replace local
deployment.

## Initial administrator setup

Before the bootstrap workflow can run, an authorised administrator must:

1. Confirm that the management account is not already in an AWS Organization.
2. Create or verify the GitHub IAM OIDC provider:

```text
Provider URL: https://token.actions.githubusercontent.com
Audience: sts.amazonaws.com
```

3. Create `LandingZoneBootstrapRole` in the management account.
4. Restrict the role trust policy to exact repository subjects. Do not use wildcard
   subjects. The plan job requires the main-branch workflow subject, and the protected
   apply job requires the `bootstrap-production` environment subject:

```json
{
  "Version": "2012-10-17",
  "Statement": [{
    "Effect": "Allow",
    "Principal": {
      "Federated": "arn:aws:iam::<MANAGEMENT_ACCOUNT_ID>:oidc-provider/token.actions.githubusercontent.com"
    },
    "Action": "sts:AssumeRoleWithWebIdentity",
    "Condition": {
      "StringEquals": {
        "token.actions.githubusercontent.com:aud": "sts.amazonaws.com",
        "token.actions.githubusercontent.com:sub": [
          "repo:<GITHUB_OWNER>/<GITHUB_REPOSITORY>:ref:refs/heads/main",
          "repo:<GITHUB_OWNER>/<GITHUB_REPOSITORY>:environment:bootstrap-production"
        ]
      }
    }
  }]
}
```

AWS IAM role trust conditions use `StringEquals`; an array of exact values is the
repository-specific equivalent of allowing only those two subjects.
5. Attach only the permissions required by the existing bootstrap root and the
   temporary state/execution-role sequence.
6. Configure GitHub variables and secrets:

| Name | Type | Purpose |
|---|---|---|
| `LZ_MANAGEMENT_ACCOUNT_ID` | Variable | 12-digit management account ID |
| `AWS_REGION` | Variable | AWS Region |
| `LZ_BOOTSTRAP_STATE_BUCKET` | Variable | Globally unique bootstrap state bucket |
| `LZ_ENVIRONMENT_STATE_PREFIX` | Variable | Environment state bucket prefix |
| `LANDING_ZONE_BOOTSTRAP_ROLE_ARN` | Secret | Exact bootstrap role ARN |
| `LZ_*_ACCOUNT_EMAIL` | Secrets | Eight unique controlled member-account emails |

Configure a protected GitHub Environment named `bootstrap-production`.
Production apply must require explicit approval.

## Run the workflow

1. Confirm this is a new AWS Organization.
2. Open Actions and select `Bootstrap AWS Landing Zone`.
3. Enter `BOOTSTRAP` in the confirmation field.
4. Review the plan artifact and Checkov reports.
5. Approve the `bootstrap-production` environment.
6. Verify the apply and remote-state migration outputs.

The workflow does not create or adopt an existing Organization. It fails if AWS
Organizations reports that an Organization already exists.

## Artifact handling

The plan may contain sensitive operational values. Only protected workflow artifact
access should be granted. Artifacts are retained for 30 days by the initial workflow
configuration.

## Manual deployment coexistence

The existing scripts remain authoritative local interfaces:

- `scripts/bootstrap-state.sh`
- `scripts/deploy-environment.sh`
- `scripts/validate-landing-zone.sh`

Manual and GitHub Actions deployment use the same S3 state and KMS configuration.
Terraform backend locking coordinates operations. GitHub concurrency does not prevent
a separate local operator from starting an apply, so verify active operations before
switching interfaces.

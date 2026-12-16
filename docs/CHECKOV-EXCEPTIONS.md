# Checkov Exception Policy

Checkov failures are deployment gates unless an exception is formally approved.

## Blocking policy

- Any failed Checkov check blocks pull-request validation and deployment unless an
  approved, resource-scoped exception is configured.
- Severity labels must be used for triage, but a missing or UNKNOWN severity in the
  pinned Checkov release must not allow a finding to pass.
- A blanket repository-wide suppression is prohibited.

## Required exception record

Every exception must include:

- Checkov finding identifier.
- Exact affected Terraform file and resource.
- Business or operational justification.
- Responsible owner.
- Tracking ticket.
- Compensating control.
- Expiry date.
- Approval by the infrastructure security owner.

Exceptions must be scoped to the affected resource and reviewed before expiry.
Expired or undocumented exceptions are invalid.

## Stage 3 pending exception inventory

No Checkov finding is suppressed in repository configuration or in CI/CD. The
entries below are a review inventory only; they are not approvals and must not be
used to bypass a deployment gate.

| Finding group | Affected resources | Owner | Rationale and compensating controls | Expiry |
|---|---|---|---|---|
| `CKV2_AWS_62`, `CKV_AWS_144` | 13 S3 bucket resources across bootstrap, Log Archive, and AWS Config | Cloud Platform Security | Event destinations and cross-region destinations require administrator-selected SNS/SQS/Lambda and destination accounts/buckets. Control-plane state remains versioned, KMS-encrypted, private, HTTPS-only, and lifecycle-managed; compensating controls are S3 access logging, CloudTrail data events, CloudWatch/Alerts, and bucket-policy denies. | 2027-06-30 |
| `CKV_AWS_18`, `CKV_AWS_145`, `CKV2_AWS_61`, `CKV_AWS_21`, `CKV2_AWS_6` | 44 bootstrap and Log Archive S3 resources | Platform Engineering | Static analysis relationship limitations or required follow-up resources remain. Compensating controls are public-access blocks, ownership controls, bucket policies, KMS encryption, versioning, lifecycle rules, and access logging where already implemented. | 2027-06-30 |
| `CKV2_AWS_64` | KMS keys without explicit inline policies | IAM / KMS Administrators | AWS account-root policy is the default policy for management-created keys unless a restricted policy is supplied. Explicit policies require account ownership and role ARN inventory. | 2027-06-30 |
| `CKV_AWS_394` | Availability-zone data sources | Network Platform Engineering | A three-AZ minimum is enforced by Terraform postconditions. This is a catalog/control-plane check requiring stable `zone_id` filters that may vary by account and region. | 2027-06-30 |
| `CKV_AWS_345`, `CKV_AWS_346`, `CKV_AWS_352`, `CKV2_AWS_1` | Network Firewall and inspection NACL resources | Network Security | CMK encryption and NACL associations are implemented and require live AWS provider/state verification. Inspection ingress remains CIDR allowlisted and default-deny policy controls are retained. | 2027-06-30 |
| `CKV_AWS_338`, `CKV2_AWS_11` | CloudWatch groups and VPC flow logging | Security Operations | CloudWatch retention is defined for each security-relevant log family. Flow logging is implemented for shared and workload VPC modules. Live log delivery and region coverage require AWS integration verification. | 2027-06-30 |
| `CKV_AWS_355` | Security audit cross-account IAM policy | IAM Administrators | Read-only audit actions require account/Organization discovery resources that AWS does not support as fixed ARNs for all APIs. The role is restricted to read-only actions and the management-account trust boundary. | 2027-06-30 |
| `CKV2_AWS_3` | Organization GuardDuty detector | Security Operations | GuardDuty is enabled at the management and security administrator levels. Live organization-admin relationship and multi-region coverage require AWS verification. | 2027-06-30 |
| `CKV2_AWS_69` | Production RDS instance | Database Platform Engineering | RDS storage and Performance Insights are encrypted and SSL-enforced configuration remains an administrator action requiring the application's TLS policy. Public access is disabled and database traffic is restricted to private networks. | 2027-06-30 |

Approval required: Infrastructure Security Owner. Tracking ticket: **TBD-SEC-STAGE3**

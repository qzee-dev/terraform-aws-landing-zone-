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

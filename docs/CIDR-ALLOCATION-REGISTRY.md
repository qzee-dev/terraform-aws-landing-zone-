# Enterprise Landing Zone CIDR Allocation Registry

This is a centralized planning and approval reference, not a Terraform input,
IPAM integration, or inventory of live AWS resources. It records only ranges
and subnet formulas found in this repository. No live AWS inventory or
Terraform state was inspected, so repository configuration does not establish
that a VPC is deployed or that an allocation has been approved.

The implementation of this register is in
[`modules/cidr-registry`](../modules/cidr-registry/README.md). It provides
read-only Terraform outputs and detects duplicates, VPC/subnet overlaps,
subnet containment failures, external-network conflicts, and reserved-range
conflicts. It intentionally does not mark a range `deployed`, `reserved`, or
`available` without live AWS and connected-network evidence.

## Status definitions

| Status | Meaning |
| --- | --- |
| Configured in repository; deployment and approval unverified | A CIDR is a Terraform default, constant, or example value. Confirm approval and deployed state separately. |
| Placeholder; unassigned | The repository requires an approved value but does not specify one. |
| Route reference only; ownership unverified | A CIDR occurs as a route or peer destination, but no VPC allocation for it is defined here. |
| Approved/reserved | Use only after the network/IPAM owner records an approval and reservation in this registry. No future allocation is approved merely by appearing here. |

## Repository allocation register

| Account / environment | VPC CIDR | Repository status and source | Subnet plan in the repository |
| --- | --- | --- | --- |
| Network / inspection | `<APPROVED_INSPECTION_VPC_CIDR>` | Placeholder; unassigned. `environments/network/terraform.tfvars.example` requires an approved CIDR, and `environments/network/variables.tf` accepts `/16` through `/20`. | TGW attachment subnets use subnet numbers 10, 11, 12; firewall subnets use 20, 21, 22. Their actual CIDRs depend on the approved parent range. |
| Shared Services | `10.40.0.0/16` | Configured in repository; deployment and approval unverified. Default in `environments/shared-services/variables.tf`. | Private: AZ-1 `10.40.10.0/24`, AZ-2 `10.40.11.0/24`, AZ-3 `10.40.12.0/24`. AWS Managed AD continues to use the first two subnets. |
| Production | `10.50.0.0/16` | Configured in repository; deployment and approval unverified. Constant in `modules/workloads/prod/main.tf`. | App: AZ-1 `10.50.10.0/24`, AZ-2 `10.50.11.0/24`, AZ-3 `10.50.12.0/24`. DB: AZ-1 `10.50.20.0/24`, AZ-2 `10.50.21.0/24`, AZ-3 `10.50.22.0/24`. |
| Staging | `10.60.0.0/16` | Configured in repository; deployment and approval unverified. Constant in `modules/workloads/stage/main.tf`. | App: AZ-1 `10.60.10.0/24`, AZ-2 `10.60.11.0/24`, AZ-3 `10.60.12.0/24`. |
| Development | `10.70.0.0/16` | Configured in repository; deployment and approval unverified. Default in `environments/workload-dev/variables.tf` and shown in its example tfvars. | App: AZ-1 `10.70.10.0/24`, AZ-2 `10.70.11.0/24`, AZ-3 `10.70.12.0/24`. |
| Sandbox | `10.80.0.0/16` | Configured in repository; deployment and approval unverified. Default in `environments/sandbox/variables.tf` and shown in its example tfvars. | App: AZ-1 `10.80.10.0/24`, AZ-2 `10.80.11.0/24`, AZ-3 `10.80.12.0/24`. |
| No VPC allocation specified | None | The Management, Security Tooling, and Log Archive environment roots do not define VPC resources. Do not assign ranges to these accounts based on this repository. | None defined. |
| Route destination; owner not established | `10.30.0.0/16` | Route reference only; ownership unverified. It appears in example route lists, but no VPC with this CIDR is defined in this repository. | None defined. Do not treat it as an available or approved allocation. |

For configured `/16` VPCs, the subnet CIDRs above are exact Terraform
calculations. AZ-1, AZ-2, and AZ-3 mean the first three available AZ names
returned in that account and Region; AWS AZ names can map to different physical
zones in different accounts. `modules/network/locals.tf` defines the three
subnet indices used by the shared network module; the workload modules also
create three AZ subnet slots. AZ-3 is additive code; deployment remains
unverified.

The Network account's subnet numbers 10/11/12 and 20/21/22 are offsets within
the future approved inspection VPC. For a `/16` inspection VPC these produce
`/24` subnets; for a `/20` they produce `/28` subnets. No absolute inspection
subnet CIDRs can be recorded until its parent CIDR is approved.

No public subnet category is currently defined. Production DB subnets are
created for the DB subnet group; the current code does not give them a separate
route table.

## Transit Gateway and routing context

The Network root defines the central Transit Gateway and inspection VPC. Its
example leaves spoke attachment IDs empty until spoke roots have been applied.
TGW attachment association and propagation are managed explicitly; the spoke
route table sends traffic to the inspection attachment, while firewall routes
use configured peer CIDRs. Each spoke root separately receives
`transit_route_cidrs` and adds routes to its VPC route table.

Example route inputs are not VPC allocations:

| Example configuration | Route CIDRs shown |
| --- | --- |
| Shared Services | `10.30.0.0/16`, `10.50.0.0/16`, `10.60.0.0/16`, `10.70.0.0/16`, `10.80.0.0/16` |
| Development, Staging, Production, and Sandbox | `10.30.0.0/16`, `10.40.0.0/16` |

These lists differ, and the repository does not establish the owner or actual
destination of `10.30.0.0/16`. Confirm the intended connectivity, all route
destinations, and any on-premises or external ranges with the network owner
before deployment. This registry preserves the examples and does not alter
route destinations or firewall peers. The AZ-3 code adds an inspection
attachment subnet but does not change TGW routing behavior.

## Allocation and approval process

The repository does not define formal approver roles. Adopt this process with
the organization’s designated network/IPAM owner before issuing new ranges:

1. Request an environment/account owner, business purpose, required size,
   region/AZ and subnet needs, connectivity requirements, and lifecycle.
2. The network/IPAM owner checks the requested range against this registry,
   all existing AWS VPCs, on-premises and connected networks, and any
   acquisition or reserved ranges. Check containment and overlap, not just
   exact duplicate CIDRs.
3. Record the request as pending. After approval, add the exact CIDR, owner,
   approval reference/date, intended subnet plan, and status `Approved/reserved`
   in a reviewed change to this registry. Do not publish a proposed range as
   approved before that review.
4. The workload owner consumes only its approved range in its own repository
   and validates the resulting plan. Update this register when the allocation
   becomes deployed or is released; release requires confirmation that the
   range is no longer in use.

## Contract for independent workload repositories

Future workload repositories can use this registry as a human-reviewed
planning reference. They should consume only a range explicitly marked
`Approved/reserved`, copy the approved value into their own environment
configuration, and retain the allocation owner and approval reference. Derive
subnets within that approved parent range and coordinate any changes back
through this registry.

This document has no Terraform resources, provider requirements, backend,
remote-state reads, generated inputs, or execution hooks. A workload repository
does not need to run bootstrap, read bootstrap state, or depend on this
repository at deployment time.

## Bootstrap and landing-zone compatibility

The existing bootstrap and deployment architecture remains the execution
authority:

- Bootstrap is a separate Terraform root. `scripts/bootstrap-state.sh`
  initializes it without a backend, then migrates its state to its S3 bucket,
  KMS key, and DynamoDB lock table.
- Environment roots retain their S3 backend declarations. After bootstrap,
  `scripts/configure-backends.sh` generates per-environment backend settings
  with dedicated buckets/keys, KMS keys, state-access roles, account
  restrictions, and S3 lockfiles (`use_lockfile = true`).
- AWS provider and role authentication remain in the existing Terraform
  roots. This registry introduces no provider initialization or account
  provisioning requirement.
- `scripts/deploy-all.sh` retains the order Log Archive, Management, Security,
  Network, Shared Services, Sandbox, Development, Staging, and Production.
  `scripts/deploy-environment.sh` retains its interactive plan-approval gate.
  No GitHub Actions workflow files were found in `.github/workflows`.
- The VPC CIDR blocks and existing AZ-1/AZ-2 subnet CIDRs are preserved. The
  Terraform change adds AZ-3 subnets; it does not apply them to AWS. Review
  each environment plan before applying.
- The Transit Gateway design and route destinations remain unchanged. The
  Network inspection attachment and firewall subnets now have three AZ slots;
  spoke attachment IDs are still supplied manually.
- Bootstrap, state, backend, provider authentication, account provisioning,
  and deployment scripts are unchanged. The registry is not a step or
  prerequisite in the bootstrap workflow.

The unresolved allocation facts are the unassigned inspection VPC CIDR, the
unverified ownership of the `10.30.0.0/16` route reference, and whether any
configured ranges are approved or deployed. Resolve these with the appropriate
network owner and live inventory; do not infer allocations from this registry.

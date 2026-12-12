# Enterprise CIDR Registry

This provider-free module is a declarative, read-only source of truth for
enterprise-wide IPv4 allocations. It creates no AWS infrastructure and has no
Terraform state of its own.

## Statuses

| Status | Meaning |
| --- | --- |
| `deployed` | Confirmed in live AWS inventory or approved Terraform state evidence. |
| `configured` | Present in repository configuration; deployment and approval are unverified. |
| `reserved` | Approved for a named future allocation and protected from other assignment. |
| `proposed` | A planning candidate or unverified route reference; not approved. |
| `available` | Confirmed unused only after checking AWS, this registry, and connected networks. |

The repository currently contains no ranges that meet the strict definitions of
`deployed`, `reserved`, or `available`. The inspection VPC is `proposed`,
configured VPCs and subnets are `configured`, and the unverified `10.30.0.0/16`
route reference is `proposed` in `external_networks`.

## Enterprise allocation inventory

| Account / environment | VPC | Status | Subnets |
| --- | --- | --- | --- |
| Networking / network | Inspection: CIDR unassigned | `proposed` | TGW/private subnet formula indices 10-12; firewall formula indices 20-22; absolute CIDRs require approval |
| Shared Services | `10.40.0.0/16` | `configured` | AZ-1/AZ-2/AZ-3 private: `10.40.10.0/24`, `10.40.11.0/24`, `10.40.12.0/24` |
| Production | `10.50.0.0/16` | `configured` | App: `10.50.10-12.0/24`; DB: `10.50.20-22.0/24` |
| Staging | `10.60.0.0/16` | `configured` | App: `10.60.10.0/24`, `10.60.11.0/24`, `10.60.12.0/24` |
| Development | `10.70.0.0/16` | `configured` | App: `10.70.10.0/24`, `10.70.11.0/24`, `10.70.12.0/24` |
| Sandbox | `10.80.0.0/16` | `configured` | App: `10.80.10.0/24`, `10.80.11.0/24`, `10.80.12.0/24` |
| Management, Log Archive, Security | No VPC recorded | — | None recorded |

`AZ-1`, `AZ-2`, and `AZ-3` mean the first three available AZ names in the
deployment region. AWS AZ names are account-local mappings, so capture an AZ ID
in `subnets` when a cross-account allocation is reconciled against live state.

## Use as a consuming module

Add the module to a Terraform root without providers or state:

```hcl
module "cidr_registry" {
  source = "../../modules/cidr-registry"
}
```

For a read-only integration, consume outputs such as `module.cidr_registry.vpcs`
or `module.cidr_registry.subnets`. Do not replace existing resource CIDR
arguments until the values are reconciled with deployed AWS state and an
approval is recorded. The existing bootstrap and environment backends remain
unchanged.

The module does not read remote state, call AWS APIs, or create infrastructure.

## Reserve a range

1. Confirm that the range is unused in live AWS, all Terraform state, on-premises
   networks, VPN/peering destinations, TGW routes, and acquisitions.
2. Add an entry to `reserved_ranges` with a stable key, owner, environment,
   purpose, region, approval reference, status `reserved`, and lifecycle.
3. Run Terraform validation and inspect `validation_errors` and `is_valid`.
4. Update the consuming root only after approval and a safe Terraform plan.

## Allocate a new account or VPC

Add the account to `accounts`, then add one or more VPC entries to `vpcs`.
Preserve deployed ranges. Include account, environment, region, purpose,
owner/approval information and lifecycle metadata. Add exact subnet entries
under `subnets` and maintain AZ names plus AZ IDs when known.

Each VPC must have a distinct CIDR. Subnets must use smaller, non-overlapping
CIDRs inside their parent VPC. Never reuse a `reserved` range.

## Register external networks

Add on-premises, VPN, peering, TGW, inspection, SaaS, or other externally
managed networks to `external_networks`. Include CIDR, owner, purpose,
connection type, status, region, source, lifecycle and approval. A route
reference alone is not evidence that the destination is owned or deployed.

## Available ranges

Do not remove an entry from `available_ranges` or add a range merely because it
is absent from a root. Populate `available_ranges` only after a complete
inventory and overlap check by the enterprise network/IPAM owner. The current
catalogue intentionally returns an empty map.

## Validation

The module reports:

- exact duplicate CIDRs;
- overlapping VPC CIDRs;
- overlapping sibling subnets;
- subnets outside their parent VPC;
- overlaps with external networks;
- overlaps with reserved ranges.

The validation converts each CIDR to numeric network start/end ranges and
compares those ranges for exact duplication, overlap and containment. It does
not rely on string equality. A Terraform `check` block fails validation with
the exact conflict list, and outputs `validation_errors` and `is_valid` expose
it to consuming modules.

Because the repository does not include live AWS or connected-network evidence,
`10.30.0.0/16` remains unverified and no range is marked as available.

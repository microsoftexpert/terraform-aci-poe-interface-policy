# SCOPE.md — terraform-aci-poe-interface-policy

## Design intent

This module manages a single Cisco ACI **PoE interface policy** (`aci_poe_interface_policy`, class
`poeIfPol`, DN `uni/infra/poeIfP-{name}`) — a fabric access policy that governs Power-over-Ethernet
behavior on switch ports (administrative state, host-detection mode, power budget, PoE VLAN, and policing
action) once bound into an interface policy group. Like other access policies, it is created directly under
the fixed `uni/infra` root rather than under a tenant. This module keeps that single object small,
identifiable (the `orchestrator:terraform` annotation is preserved), and secure by default (PoE
administratively disabled until explicitly enabled), and emits the policy DN that an interface policy group
consumes to apply it to a set of ports.

## In scope

- `aci_poe_interface_policy.this` — the PoE interface policy (single keystone). Includes the metadata tail
  (`annotation`, `name_alias`, `description`, `owner_key`, `owner_tag`), the `annotations` / `tags`
  key-value lists, and the typed `relation_to_application_epg`.

## Out of scope / consumed by DN

- The interface policy group that binds this policy to physical ports — owned by its own access-policy
  module and consumes this policy's `id` (DN) by reference.
- Any application EPG referenced by `relation_to_application_epg` — owned by `terraform-aci-application-epg`
  and consumed by DN.

## Consumes

| Input | Type | Source module |
|---|---|---|
| `poe_interface_policy` | `object({ name, admin_state, host_mode, maximum_power, poe_vlan, policing_action, port_priority_high, annotation, name_alias, description, owner_key, owner_tag, annotations, tags, relation_to_application_epg })` | caller |
| `poe_interface_policy.relation_to_application_epg.application_epg_dn` | string (DN) | terraform-aci-application-epg |

The PoE interface policy is a fabric-scoped object created directly under `uni/infra` — it takes **no**
parent DN, and it never takes credentials or the APIC URL (those are provider/caller configuration).

## 🔑 Required APIC Roles & Privileges

- **Create / modify / delete a PoE interface policy:** the `admin` role, or a custom role with
  `fabric-access-policy` (a.k.a. `fabric-connectivity`/`access-connectivity`) **write** privilege in the
  `all` (fabric-wide) security domain. Access policies are fabric-scoped, not tenant-scoped, so
  tenant-admin roles cannot manage this object.
- **Referenced application EPG:** **read** on the EPG targeted by `relation_to_application_epg`.

## Cisco ACI Prerequisites

- A reachable APIC (`ACI_URL`) whose version is compatible with the `~> 2.20` provider, configured and
  authenticated by the caller (never in this module). `admin_state`, `poe_vlan`, and the typed application
  EPG relation require APIC 4.0(1h) or later.
- In production, the provider set with `insecure = false` and proper CA trust (the provider default
  `insecure = true` is not a safe steady state).
- Any application EPG referenced by `relation_to_application_epg` must exist so the provider's DN validation
  passes.
- The interface policy group that consumes this policy's DN must be created separately — this module does
  not bind the policy to any port.

## Emits

| Output | Description | Consumed by |
|---|---|---|
| `id` | PoE interface policy DN (`uni/infra/poeIfP-{name}`) | Interface policy group modules binding PoE to switch ports |
| `name` | Policy name | composition / audit |

## Provider gotchas

- `name` is immutable (force-new) — a change replaces the policy, and any interface policy group still
  referencing the old DN loses its binding.
- The live provider schema exposes `relation_to_application_epg` as a typed nested attribute (`target_dn`
  plus its own `annotation`/`annotations`/`tags`) despite the provider's published documentation labeling
  this resource as classic (SDKv2) — this module verified the shape against the live schema and models the
  typed relation accordingly, leaving the relation's own nested metadata unmanaged (as with this suite's
  other single-field typed relations).
- `admin_state`, `host_mode`, and `policing_action` are closed enums; the provider rejects any other string
  at plan time via schema validation.
- `port_priority_high` is rendered by the provider as the strings `"yes"`/`"no"`; this module surfaces it as
  a `bool` for ergonomics.
- `maximum_power` is a string-typed field constrained to the numeric range 4000-60000 (milliwatts); this
  module validates the range at plan time.
- `validate_relation_dn` (provider default `true`) fails apply if `relation_to_application_epg` points at an
  EPG that does not exist.
- This resource has no `parent_dn`/`tenant_dn` argument at all — its position under `uni/infra` is fixed by
  the provider, unlike tenant-scoped objects that require an explicit parent DN.

## Design decisions

- Per this module suite's standalone-keystone convention, the single resource is
  `aci_poe_interface_policy.this` and the policy `id` (its DN) is emitted first for cross-module wiring.
- Per this suite's secure-by-default convention, the minimal call preserves the `orchestrator:terraform`
  annotation, leaves PoE administratively disabled, and forces no relation — nothing permissive by
  omission.
- Per this suite's type-is-the-contract convention, `annotations` / `tags` are accepted as `{key = value}`
  maps (unique keys by construction) and converted to the provider's list shape, boolean-like fields are
  surfaced as `bool` and rendered to `"yes"`/`"no"`, and `name` is length/character validated at plan time.
- Per this suite's scope convention, this fabric-scoped access policy takes no parent DN and no provider
  configuration — scope is the object's own DN under the fixed infra root, and authentication is the
  caller's concern.

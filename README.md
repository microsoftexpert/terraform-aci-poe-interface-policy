# 💙 Cisco ACI **PoE Interface Policy** Terraform Module

> Manage a Cisco ACI **PoE interface policy** — a fabric access policy (class `poeIfPol`, DN `uni/infra/poeIfP-{name}`) that governs Power-over-Ethernet behavior on switch ports — as a typed, secure-by-default building block targeting `CiscoDevNet/aci ~> 2.20`.

![Terraform](https://img.shields.io/badge/Terraform-%3E%3D1.3.0-7B42BC?logo=terraform&logoColor=white)
![Provider](https://img.shields.io/badge/CiscoDevNet%2Faci-~%3E%202.20-00BCEB?logo=cisco&logoColor=white)
![Module Version](https://img.shields.io/badge/module-v1.0.0-1F6FEB)
![Type](https://img.shields.io/badge/type-standalone-8957E5)
![Resources](https://img.shields.io/badge/resources-1-2E7D32)

## 🧩 Overview

This module manages a single ACI PoE interface policy and its metadata tail as one coherent, secure-by-default unit:

- 🔌 **The PoE interface policy** (`aci_poe_interface_policy.this`) — a fabric access policy in the ACI Management Information Tree (MIT), addressed by the Distinguished Name `uni/infra/poeIfP-{name}`, that controls Power-over-Ethernet admin state, host-detection mode, power budget, PoE VLAN, and policing action on the switch ports it is bound to.
- 🏷️ **The ACI metadata tail** — `annotation` (preserved as `orchestrator:terraform` so Terraform-managed objects are identifiable in APIC), `name_alias`, and `description`, plus `owner_key` / `owner_tag` and the `annotations` / `tags` key-value lists.
- 🔗 **A typed application-EPG relation** — an optional `relation_to_application_epg` that binds the policy to an application EPG by DN.
- 🔑 **Scope, not credentials** — the policy is a fabric access-policy object created directly under `uni/infra` with no parent DN; authentication and the APIC URL are the caller's provider concern and are never module variables.

> 💡 **Why it matters:** PoE misconfiguration silently under-powers or trips policing on connected devices (phones, access points, cameras) — a typed, versioned policy with a safe default (PoE disabled, auto-detect, err-disable on violation) prevents an accidental fabric-wide power event and makes every change to powered-port behavior auditable.

## ❤️ Support this project

If these Terraform modules have been helpful to you or your organization, I'd appreciate your support
in any of the following ways:

- ⭐ **Star this repository** to help others discover this Terraform module.
- 🤝 **Connect with me on LinkedIn:** [linkedin.com/in/microsoftexpert](https://www.linkedin.com/in/microsoftexpert)
- ☕ **Buy me a coffee:** [buymeacoffee.com/microsoftexpert](https://buymeacoffee.com/microsoftexpert)

Whether it's a star, a professional connection, or a coffee, every gesture helps keep these modules
actively maintained and continually improving. Thank you for being part of the community!

## 🗺️ Where this fits in the family

```mermaid
graph LR
  apic["Cisco APIC fabric (provider auth, out of band)"]:::ext
  poe["terraform-aci-poe-interface-policy (this module)"]:::this
  cls["aci_poe_interface_policy - class poeIfPol - DN uni/infra/poeIfP-{name}"]:::keystone
  ipg["Interface policy group (leaf/PC/vPC access port policy group)"]:::sib
  epg["terraform-aci-application-epg"]:::sib

  apic -->|"provider configured by caller"| poe
  poe -->|"manages"| cls
  cls -->|"policy DN bound into"| ipg
  epg -->|"application_epg_dn"| poe

  classDef this fill:#00BCEB,color:#fff,stroke:#00BCEB;
  classDef keystone fill:#0D274D,color:#fff,stroke:#0D274D;
  classDef sib fill:#f5f5f5,color:#333,stroke:#cccccc;
  classDef ext fill:#eeeeff,color:#333,stroke:#9999ff;
```

The PoE interface policy is a fabric access-policy object. It takes no parent DN — it is created directly under the fixed `uni/infra` root — and emits an `id` (its DN, `uni/infra/poeIfP-{name}`) that an interface policy group consumes to apply PoE behavior to a set of switch ports. It optionally consumes an application EPG's DN (from `terraform-aci-application-epg`) for the typed `relation_to_application_epg`.

## 🧬 What this module builds

```mermaid
graph TD
  n["poe_interface_policy.name (required, immutable)"]:::in
  st["admin_state / host_mode / policing_action (enums)"]:::in
  pw["maximum_power / poe_vlan / port_priority_high"]:::in
  meta["annotation / name_alias / description / owner_key / owner_tag"]:::in
  at["annotations / tags (key/value maps)"]:::in
  rel["relation_to_application_epg (typed)"]:::in
  this["aci_poe_interface_policy.this (keystone, poeIfPol)"]:::this
  oid["output: id (DN uni/infra/poeIfP-{name})"]:::out
  onm["output: name"]:::out

  n --> this
  st --> this
  pw --> this
  meta --> this
  at --> this
  rel --> this
  this --> oid
  this --> onm

  classDef this fill:#00BCEB,color:#fff,stroke:#00BCEB;
  classDef in fill:#f5f5f5,color:#333,stroke:#cccccc;
  classDef out fill:#eeeeff,color:#333,stroke:#9999ff;
```

**Resource inventory**

| Resource | Name | Cardinality | Role |
|---|---|---|---|
| `aci_poe_interface_policy` | `this` | 1 (keystone) | The PoE interface policy (`poeIfPol`) — admin state, power budget, host-detection mode, PoE VLAN, and policing action. |

## ✅ Provider / Versions

| Requirement | Value |
|---|---|
| Terraform | `>= 1.3.0` (uses `optional()` object defaults) |
| Provider | `CiscoDevNet/aci ~> 2.20` |
| Provider block | **None in this module** — the caller configures and authenticates the provider (username/password, X.509 signature, or login domain) out of band. |
| Scope | None — the policy is a fabric access-policy object created directly under `uni/infra` (no parent DN). |

**Schema notes that bite** (verified against the live provider schema):

- 🔒 **`poe_interface_policy.name` is immutable.** Changing it forces replacement — a new policy DN, and any interface policy group still bound to the old DN loses its reference.
- ℹ️ **No `parent_dn` argument exists on this resource at all.** Unlike tenant-scoped objects (which take an explicit `parent_dn`/`tenant_dn`), this access policy's position under `uni/infra` is fixed by the provider — the module correctly takes no parent-DN variable.
- ⚠️ **`relation_to_application_epg` is a typed nested attribute in the live schema**, even though the provider's published documentation describes this resource as classic (SDKv2). This module verified the shape live and models it as a typed relation (`application_epg_dn` → `target_dn`), consistent with this suite's other single-field typed relations; the relation's own nested `annotation`/`annotations`/`tags` are left unmanaged.
- ⚠️ **`admin_state`, `host_mode`, and `policing_action` are closed enums**, confirmed against the live schema validator: `admin_state` is `disabled | enabled`; `host_mode` is `auto | never | static`; `policing_action` is `err-dis | log | none`. Any other value is rejected at plan time.
- ℹ️ **`port_priority_high` is rendered by the provider as `"yes"`/`"no"`** (confirmed live: `yes | no`); this module surfaces it as `bool` and converts it in `main.tf`.
- ⚠️ **`maximum_power` is a string-typed field with a numeric range constraint (4000-60000 milliwatts).** The module validates the numeric range at plan time even though the underlying type is `string`.
- ℹ️ **`poe_vlan` accepts `"unknown"` (the default) or a VLAN identifier string** — the live schema does not expose it as a closed enum, so this module does not over-constrain it beyond type.
- ℹ️ **`id` is the DN** (`uni/infra/poeIfP-{name}`), computed by APIC at create. It is the value an interface policy group binds to.
- ⚠️ **`validate_relation_dn` (provider default `true`)** means a `relation_to_application_epg` pointing at an EPG that does not yet exist will fail at apply — create the EPG first, or wire it by reference.

## 🔑 Required APIC Roles & Privileges

Scope the caller's APIC login to the least privilege this module needs:

- **Create / modify / delete a PoE interface policy:** the `admin` role, or a custom role with fabric access-policy **write** privilege, scoped to the `all` (fabric-wide) security domain. Access policies are fabric-scoped, not tenant-scoped — a `tenant-admin` role cannot manage this object.
- **Referenced application EPG:** **read** on the EPG targeted by `relation_to_application_epg`.

The module never sees a credential — authentication is a provider/caller concern supplied out of band (e.g. `ACI_USERNAME` / `ACI_PASSWORD`, or `ACI_PRIVATE_KEY` / `ACI_CERT_NAME` for signature-based auth).

## Cisco ACI Prerequisites

- A reachable Cisco APIC (`ACI_URL`) whose version is compatible with the `~> 2.20` provider, with the provider configured and authenticated by the caller. `admin_state`, `poe_vlan`, and the typed application-EPG relation require APIC 4.0(1h) or later.
- In production, the provider should be configured with `insecure = false` and proper CA trust — the provider's own default (`insecure = true`, skip TLS verification) is not a safe steady state.
- A security domain spanning `all` (fabric-wide) for the role managing this object.
- If you set `relation_to_application_epg`, the referenced application EPG must exist (or be created in the same configuration) so the provider's DN validation passes.
- The interface policy group that ultimately applies this policy to switch ports must be created separately — this module only manages the policy object itself.

## 📁 Module Structure

```
terraform-aci-poe-interface-policy/
├── providers.tf     # terraform{} + required_providers (aci ~> 2.20); no provider block
├── variables.tf     # the poe_interface_policy object — deeply typed, secure defaults, heredoc schema, validations
├── main.tf          # aci_poe_interface_policy.this (keystone) + metadata tail + typed EPG relation
├── outputs.tf       # id (the DN) first, then name
├── README.md        # this document
├── SCOPE.md         # cross-module contract (scope, consumes/emits, roles, prerequisites)
├── LICENSE          # MIT
└── .gitignore       # canonical library ignore set
```

## ⚙️ Quick Start

```hcl
# The caller configures the provider (authentication is out of band).
provider "aci" {
  # username / password, or private_key + cert_name for signature auth;
  # url = "https://apic.example.com"; set insecure = false in production.
}

module "poe_policy" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-poe-interface-policy.git?ref=v1.0.0"

  poe_interface_policy = {
    name        = "access-poe-default"
    description = "Default PoE posture for access-layer ports"
  }
}

output "poe_interface_policy_dn" {
  value = module.poe_policy.id # bind this DN into an interface policy group's PoE relation
}
```

## 🔌 Cross-Module Contract

**Consumes**

| Input | Type | Typical source |
|---|---|---|
| `poe_interface_policy` | `object({...})` | caller (policy name + PoE knobs + metadata tail + optional EPG relation) |
| `poe_interface_policy.relation_to_application_epg.application_epg_dn` | string (DN) | `terraform-aci-application-epg` |

**Emits**

| Output | Description | Consumed by |
|---|---|---|
| `id` | PoE interface policy DN (`uni/infra/poeIfP-{name}`) — primary reference | Interface policy group modules binding PoE to switch ports |
| `name` | Policy name | composition / audit |

## 📚 Example Library

<details><summary><strong>1 · Minimal — a PoE policy with secure defaults</strong></summary>

```hcl
module "poe_policy" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-poe-interface-policy.git?ref=v1.0.0"

  poe_interface_policy = {
    name = "access-poe-default"
  }
}
```

> 💡 The minimal call creates only the policy. `admin_state` stays `disabled`, `host_mode` stays `auto`, `policing_action` stays `err-dis`, and `annotation` is preserved as `orchestrator:terraform` — nothing permissive is introduced.
</details>

<details><summary><strong>2 · Enabling PoE on access ports</strong></summary>

```hcl
module "poe_policy" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-poe-interface-policy.git?ref=v1.0.0"

  poe_interface_policy = {
    name        = "access-poe-enabled"
    admin_state = "enabled"
  }
}
```

> ⚠️ Enabling PoE is a deliberate opt-in — the safe default is `disabled` until a port group is explicitly bound to a policy with `admin_state = "enabled"`.
</details>

<details><summary><strong>3 · A fixed power budget for phones</strong></summary>

```hcl
module "poe_policy" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-poe-interface-policy.git?ref=v1.0.0"

  poe_interface_policy = {
    name          = "voice-poe"
    admin_state   = "enabled"
    maximum_power = "15400"
    description   = "IP phone power budget (802.3af class 3)"
  }
}
```

> ℹ️ `maximum_power` is milliwatts and must fall within 4000-60000; this module validates the range at plan time.
</details>

<details><summary><strong>4 · Static host mode for known non-negotiating devices</strong></summary>

```hcl
module "poe_policy" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-poe-interface-policy.git?ref=v1.0.0"

  poe_interface_policy = {
    name        = "camera-poe"
    admin_state = "enabled"
    host_mode   = "static"
    description = "Fixed-power PoE for cameras that do not negotiate class"
  }
}
```

> ℹ️ `host_mode = "static"` skips device-classification negotiation — use it only for devices known not to negotiate correctly.
</details>

<details><summary><strong>5 · Never-detect mode (PoE explicitly withheld)</strong></summary>

```hcl
module "poe_policy" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-poe-interface-policy.git?ref=v1.0.0"

  poe_interface_policy = {
    name      = "no-poe"
    host_mode = "never"
  }
}
```

> 🔒 `host_mode = "never"` guarantees the bound ports never energize PoE, regardless of `admin_state` — a defense-in-depth option for ports that should never power a device.
</details>

<details><summary><strong>6 · High port priority for critical devices</strong></summary>

```hcl
module "poe_policy" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-poe-interface-policy.git?ref=v1.0.0"

  poe_interface_policy = {
    name                = "critical-poe"
    admin_state         = "enabled"
    port_priority_high  = true
    description         = "High-priority PoE allocation for critical infrastructure ports"
  }
}
```

> ℹ️ `port_priority_high` is exposed as `bool` and rendered to the provider's `"yes"`/`"no"` string; high priority is allocated power first when the switch's PoE budget is constrained.
</details>

<details><summary><strong>7 · Policing action tuned to log-only</strong></summary>

```hcl
module "poe_policy" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-poe-interface-policy.git?ref=v1.0.0"

  poe_interface_policy = {
    name            = "lab-poe"
    admin_state     = "enabled"
    policing_action = "log"
    description     = "Lab ports — log policing violations instead of err-disabling"
  }
}
```

> ⚠️ The secure default is `err-dis` (shut the port down on a policing violation). Only relax to `log` or `none` on non-production ports where availability is prioritized over containment.
</details>

<details><summary><strong>8 · A dedicated PoE VLAN</strong></summary>

```hcl
module "poe_policy" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-poe-interface-policy.git?ref=v1.0.0"

  poe_interface_policy = {
    name        = "voice-poe-vlan"
    admin_state = "enabled"
    poe_vlan    = "110"
    description = "Voice VLAN advertised alongside PoE negotiation"
  }
}
```

> ℹ️ Leave `poe_vlan` at its default `"unknown"` unless the attached devices rely on PoE-VLAN signaling.
</details>

<details><summary><strong>9 · A typed application-EPG relation</strong></summary>

```hcl
module "poe_policy" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-poe-interface-policy.git?ref=v1.0.0"

  poe_interface_policy = {
    name        = "voice-poe"
    admin_state = "enabled"
    relation_to_application_epg = {
      application_epg_dn = "uni/tn-core-prod/ap-voice/epg-phones"
    }
  }
}
```

> ⚠️ The referenced application EPG must exist (or be created in the same apply). With the provider's `validate_relation_dn` default of `true`, a dangling relation fails at apply — fix the missing EPG rather than disabling validation.
</details>

<details><summary><strong>10 · User metadata via the annotations (tagAnnotation) list</strong></summary>

```hcl
module "poe_policy" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-poe-interface-policy.git?ref=v1.0.0"

  poe_interface_policy = {
    name = "access-poe-default"
    annotations = {
      "cost-center" = "CC-4021"
      "owner"       = "network-platform"
    }
  }
}
```

> ℹ️ `annotations` is given as an ergonomic `{ key = value }` map and rendered as the ACI `tagAnnotation` `{key, value}` list. Keys are unique by construction.
</details>

<details><summary><strong>11 · Classification tags (tagTag) list and ownership keys</strong></summary>

```hcl
module "poe_policy" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-poe-interface-policy.git?ref=v1.0.0"

  poe_interface_policy = {
    name      = "access-poe-default"
    owner_key = "cmdb-9931"
    owner_tag = "provisioned-by-network-automation"
    tags = {
      "tier" = "access"
    }
  }
}
```

> ℹ️ `owner_key` / `owner_tag` let external systems correlate this object with their own records; `tags` maps to the ACI `tagTag` list for classification.
</details>

<details><summary><strong>12 · Display alias and description</strong></summary>

```hcl
module "poe_policy" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-poe-interface-policy.git?ref=v1.0.0"

  poe_interface_policy = {
    name        = "access-poe-default"
    name_alias  = "Access PoE Default"
    description = "Default PoE posture applied to standard access-layer port groups"
  }
}
```

> ℹ️ `name_alias` is a display alias shown in the APIC GUI; `name` remains the immutable identity encoded in the DN.
</details>

<details><summary><strong>13 · Many PoE policies from one definition (caller-side for_each)</strong></summary>

```hcl
locals {
  poe_policies = {
    "voice"    = { name = "voice-poe", admin_state = "enabled", maximum_power = "15400" }
    "camera"   = { name = "camera-poe", admin_state = "enabled", host_mode = "static" }
    "no-poe"   = { name = "no-poe", host_mode = "never" }
  }
}

module "poe_policies" {
  source   = "git::https://github.com/microsoftexpert/terraform-aci-poe-interface-policy.git?ref=v1.0.0"
  for_each = local.poe_policies

  poe_interface_policy = each.value
}

output "poe_policy_dns" {
  value = { for k, m in module.poe_policies : k => m.id }
}
```

> 💡 Instantiate the module with `for_each` to manage a fleet of PoE policies from a single, auditable map.
</details>

<details><summary><strong>14 · Reading outputs for downstream wiring</strong></summary>

```hcl
module "poe_policy" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-poe-interface-policy.git?ref=v1.0.0"
  poe_interface_policy = { name = "access-poe-default" }
}

output "poe_interface_policy_dn"   { value = module.poe_policy.id }   # uni/infra/poeIfP-access-poe-default
output "poe_interface_policy_name" { value = module.poe_policy.name }
```

</details>

<details><summary><strong>15 · 🏗️ End-to-end composition — tenant → EPG → PoE interface policy</strong></summary>

```hcl
provider "aci" {
  # configured + authenticated by the caller; insecure = false in production
}

# 1) The keystone tenant — the root the application EPG nests under.
module "tenant" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-tenant.git?ref=v1.0.0"
  tenant = { name = "core-prod", description = "Core production tenant" }
}

# 2) An application profile + EPG that PoE-powered endpoints (phones) attach to.
module "ap" {
  source              = "git::https://github.com/microsoftexpert/terraform-aci-application-profile.git?ref=v1.0.0"
  tenant_dn           = module.tenant.id
  application_profile = { name = "voice" }
}

module "epg" {
  source                 = "git::https://github.com/microsoftexpert/terraform-aci-application-epg.git?ref=v1.0.0"
  application_profile_dn = module.ap.id
  application_epg        = { name = "phones" }
}

# 3) A fabric-scoped PoE interface policy — no parent DN — bound to that EPG.
module "poe_policy" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-poe-interface-policy.git?ref=v1.0.0"

  poe_interface_policy = {
    name          = "voice-poe"
    admin_state   = "enabled"
    maximum_power = "15400"
    relation_to_application_epg = {
      application_epg_dn = module.epg.id
    }
  }
}

output "poe_interface_policy_dn" { value = module.poe_policy.id }
```

> 🏗️ The tenant and EPG establish where the powered endpoints attach; the PoE interface policy is a sibling fabric-scoped object wired to that EPG by DN, and its own `id` is what an interface policy group binds to the physical ports carrying those endpoints.
</details>

## 📥 Inputs

| Name | Type | Required | Default | Description |
|---|---|:--:|---|---|
| `poe_interface_policy` | `object({...})` | ✅ | — | The PoE interface policy: `name` (required, immutable) plus PoE behavior knobs, the metadata tail, and an optional typed application-EPG relation. |

<details><summary><strong>Full input schema (from <code>variables.tf</code>)</strong></summary>

```hcl
variable "poe_interface_policy" {
  type = object({
    name               = string                                     # REQUIRED, immutable (force-new), 1-64 chars
    admin_state        = optional(string, "disabled")               # disabled | enabled
    host_mode          = optional(string, "auto")                    # auto | never | static
    maximum_power      = optional(string, "30000")                   # numeric string, 4000-60000 (milliwatts)
    poe_vlan           = optional(string, "unknown")                 # "unknown" or a VLAN identifier string
    policing_action    = optional(string, "err-dis")                 # err-dis | log | none
    port_priority_high = optional(bool, false)                       # rendered to "yes"/"no"
    annotation         = optional(string, "orchestrator:terraform")  # ACI annotation marker (kept identifiable)
    name_alias         = optional(string, null)                      # GUI display alias
    description        = optional(string, null)                      # free-form description
    owner_key          = optional(string, null)                      # client correlation key
    owner_tag          = optional(string, null)                      # client correlation tag
    annotations        = optional(map(string), {})                   # tagAnnotation {key,value} pairs as a {key = value} map
    tags               = optional(map(string), {})                   # tagTag {key,value} pairs as a {key = value} map
    relation_to_application_epg = optional(object({                  # typed relation, by application EPG DN
      application_epg_dn = string
    }), null)
  })
  # validation: name is 1-64 chars and matches ^[a-zA-Z0-9_.:-]+$ (ACI naming rules);
  # admin_state / host_mode / policing_action are validated closed enums;
  # maximum_power is validated numeric and within 4000-60000.
}
```

</details>

## 🧾 Outputs

| Output | Description | Notes |
|---|---|---|
| `id` | PoE interface policy Distinguished Name (`uni/infra/poeIfP-{name}`) | Primary cross-module reference — bind into an interface policy group. |
| `name` | Policy name | For composition / audit. |

## 🧠 Architecture Notes

- **One keystone, no parent DN, no children.** `aci_poe_interface_policy.this` is the single resource, and it is the only module in this suite (alongside other fabric/access-policy modules) that takes no parent-DN input at all — its position under `uni/infra` is fixed by the provider.
- **Migrated-shape relation despite classic-labeled docs.** The live provider schema exposes `relation_to_application_epg` as a typed nested attribute; this module trusts the live schema over the published doc's classic/SDKv2 characterization and models the relation accordingly (assigned with `=`, not an HCL block).
- **Unmanaged when empty.** When `annotations` / `tags` are empty the module passes `null` rather than an empty list, so it never fights provider-computed state or produces a spurious diff.
- **Immutable identity.** `poe_interface_policy.name` is force-new: a rename destroys and recreates the policy, and any interface policy group still referencing the old DN loses its binding. The two `name` validations reject length/character violations at plan time.
- **Bool-to-string rendering.** `port_priority_high` is accepted as `bool` and rendered to the provider's `"yes"`/`"no"` string in `main.tf` — the caller never writes provider-native string booleans.
- **Secure by omission.** The minimal call preserves the `orchestrator:terraform` annotation, leaves PoE administratively disabled, and sets no relation — nothing permissive is created by default.

## 🧱 Design Principles

| Concern | Secure default | How to opt out (deliberately) |
|---|---|---|
| `poe_interface_policy.admin_state` | `disabled` — PoE is off until explicitly enabled | Set `admin_state = "enabled"` on ports that require it. |
| `poe_interface_policy.policing_action` | `err-dis` — a policing violation shuts the port down | Relax to `log` or `none` only on non-production ports. |
| `poe_interface_policy.host_mode` | `auto` — standard negotiated detection | Set `never` to guarantee no PoE is ever supplied, or `static` for known non-negotiating devices. |
| `poe_interface_policy.annotation` | `orchestrator:terraform` — Terraform-managed objects stay identifiable in APIC | Extend the marker (e.g. add a team suffix); do not blank it. |
| `annotations` / `tags` | `{}` — no user metadata managed, no spurious diffs | Populate the maps explicitly. |
| `relation_to_application_epg` | `null` — no relation forced | Set it to bind an application EPG by DN. |
| Transport (provider) | This suite instructs callers to set `insecure = false` with CA trust | The provider default is `insecure = true`; do not keep it as a steady state. |
| Secrets | None accepted or emitted | n/a — the policy carries no secret material; credentials are provider config. |

## 🚀 Runbook

```bash
# From the module directory (offline, no credentials, no backend):
terraform init -backend=false
terraform validate
terraform fmt -check
```

- Pin the module by immutable tag: `?ref=v1.0.0` — never a branch.
- This module is plan-only from the library's perspective. A human runs `terraform plan` / `apply` against a sub-production APIC from their own pipeline, with a login scoped to the permissions above. No cloud apply happens here.

## 🧪 Testing

The offline proof gate for this module:

- ✅ `terraform validate` — parses the module, resolves the `poe_interface_policy` object type, runs the `name`/enum/range validations, and confirms every argument exists in the provider schema.
- ✅ `terraform fmt -check` — canonical formatting.
- ⛔ **Not exercised offline** (only a real `plan` / `apply` against an APIC covers these): DN validation of `relation_to_application_epg` (server-side `validate_relation_dn`), APIC-side name-collision checks, PoE hardware negotiation behavior, and the computed DN returned as `id`.

## 💬 Example Output

```text
$ terraform output
id   = "uni/infra/poeIfP-access-poe-default"
name = "access-poe-default"
```

## 🔍 Troubleshooting

| Symptom | Cause | Fix |
|---|---|---|
| `poe_interface_policy.name must be 1-64 characters` | Name is empty or too long | Use a 1-64 character name. |
| `poe_interface_policy.name may contain only letters, digits, and the characters _ . : -` | Name has spaces or unsupported characters | Remove spaces/special characters (ACI naming rules). |
| `poe_interface_policy.admin_state must be one of: disabled, enabled` | Value outside the closed enum | Use `disabled` or `enabled`. |
| `poe_interface_policy.maximum_power must be a numeric string between 4000 and 60000` | `maximum_power` out of range or non-numeric | Supply a numeric string within 4000-60000 milliwatts. |
| Changing `name` wants to destroy/recreate the policy | `poe_interface_policy.name` is immutable (force-new) | Treat a rename as a migration; expect the policy (and any interface policy group binding) to need re-linking. |
| Apply fails validating the application-EPG relation | `relation_to_application_epg` targets an EPG that does not exist | Create the EPG first (or in the same apply); do not disable `validate_relation_dn`. |
| `Post ... 401` / authentication error | Provider not configured or wrong credentials | Configure the `aci` provider with valid credentials and `url`; prefer signature auth for automation. |
| TLS verification error against the APIC | `insecure = false` (correct) but no CA trust | Install the APIC's CA chain in the caller's trust store rather than reverting to `insecure = true`. |

## 🔗 Related Docs

- Cisco ACI provider — [`aci_poe_interface_policy`](https://registry.terraform.io/providers/CiscoDevNet/aci/latest/docs/resources/poe_interface_policy)
- Cisco ACI provider — [provider configuration & authentication](https://registry.terraform.io/providers/CiscoDevNet/aci/latest/docs)
- Cisco APIC object model — class `poeIfPol` (the PoE interface policy).
- Sibling modules: `terraform-aci-tenant`, `terraform-aci-application-profile`, `terraform-aci-application-epg`, and this fabric's interface policy group / access-policy modules that bind this policy's DN to switch ports.
- This module's `SCOPE.md` — the cross-module contract.

---

> 💙 *"Infrastructure as Code should be standardized, consistent, and secure."*

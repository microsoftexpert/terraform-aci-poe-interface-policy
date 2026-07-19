# ── Keystone: the PoE interface policy ──────────────────────────────────────────
# The PoE interface policy (poeIfPol) is a fabric access policy created directly
# under the fixed infra root; its id is the Distinguished Name
# uni/infra/poeIfP-{name}. It takes no parent DN — unlike tenant-scoped objects,
# this resource has a single fixed parent (`uni/infra`) that the provider wires
# implicitly. `name` is immutable — a change forces a new policy.
resource "aci_poe_interface_policy" "this" {
  name = var.poe_interface_policy.name

  admin_state     = var.poe_interface_policy.admin_state
  host_mode       = var.poe_interface_policy.host_mode
  maximum_power   = var.poe_interface_policy.maximum_power
  poe_vlan        = var.poe_interface_policy.poe_vlan
  policing_action = var.poe_interface_policy.policing_action

  # Boolean knob surfaced as bool for ergonomics, rendered to the provider's
  # "yes"/"no" string.
  port_priority_high = var.poe_interface_policy.port_priority_high ? "yes" : "no"

  # Metadata tail.
  annotation  = var.poe_interface_policy.annotation
  name_alias  = var.poe_interface_policy.name_alias
  description = var.poe_interface_policy.description
  owner_key   = var.poe_interface_policy.owner_key
  owner_tag   = var.poe_interface_policy.owner_tag

  # ACI metadata lists (tagAnnotation / tagTag). Accepted as {key = value} maps for
  # ergonomics and converted to the provider's {key, value} object shape. Left null
  # when empty so the module never fights provider-computed state.
  annotations = length(var.poe_interface_policy.annotations) > 0 ? [
    for k, v in var.poe_interface_policy.annotations : { key = k, value = v }
  ] : null
  tags = length(var.poe_interface_policy.tags) > 0 ? [
    for k, v in var.poe_interface_policy.tags : { key = k, value = v }
  ] : null

  # Typed relation (migrated resource shape) to the application EPG this interface
  # policy applies to, by DN. Null leaves the relation unmanaged.
  relation_to_application_epg = var.poe_interface_policy.relation_to_application_epg == null ? null : {
    target_dn = var.poe_interface_policy.relation_to_application_epg.application_epg_dn
  }
}

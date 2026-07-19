variable "poe_interface_policy" {
  description = <<-EOT
    The PoE interface policy to manage (resource aci_poe_interface_policy, class
    poeIfPol, DN uni/infra/poeIfP-{name}).

    A PoE interface policy is a fabric access policy that governs Power-over-
    Ethernet behavior on switch ports (admin state, host-detection mode, power
    budget, PoE VLAN, and policing action) once bound into an interface policy
    group. It is a fabric-scoped object created directly under `uni/infra` — it
    takes no parent DN. The minimal call (only `name`) produces the safe object:
    PoE administratively disabled, auto host-detection, err-disable on policing
    violation, and no application-EPG relation forced.

    object({
      name                = string                                     # REQUIRED. Policy name; immutable — a change forces replacement. 1-64 chars.
      admin_state         = optional(string, "disabled")               # disabled | enabled. PoE is off by default.
      host_mode           = optional(string, "auto")                   # auto | never | static. Powered-device detection mode.
      maximum_power       = optional(string, "30000")                  # Power budget in milliwatts, 4000-60000.
      poe_vlan            = optional(string, "unknown")                # PoE VLAN identifier, or "unknown" to leave it unset.
      policing_action     = optional(string, "err-dis")                # err-dis | log | none. Action taken on a policing violation.
      port_priority_high  = optional(bool, false)                      # Enable high port-priority for PoE power allocation.
      annotation          = optional(string, "orchestrator:terraform") # ACI annotation marker; preserved so Terraform-managed objects are identifiable in APIC.
      name_alias          = optional(string, null)                     # Display alias shown in the APIC GUI.
      description         = optional(string, null)                    # Free-form description.
      owner_key           = optional(string, null)                    # Client key for entity correlation.
      owner_tag           = optional(string, null)                     # Client tag (e.g. who/what created the object).
      annotations         = optional(map(string), {})                 # ACI tagAnnotation {key,value} pairs, given as a {key = value} map. Empty manages none.
      tags                = optional(map(string), {})                 # ACI tagTag {key,value} pairs, given as a {key = value} map. Empty manages none.
      relation_to_application_epg = optional(object({                 # Typed relation to the application EPG the interface policy applies to, by DN.
        application_epg_dn = string
      }), null)
    })
  EOT

  type = object({
    name               = string
    admin_state        = optional(string, "disabled")
    host_mode          = optional(string, "auto")
    maximum_power      = optional(string, "30000")
    poe_vlan           = optional(string, "unknown")
    policing_action    = optional(string, "err-dis")
    port_priority_high = optional(bool, false)
    annotation         = optional(string, "orchestrator:terraform")
    name_alias         = optional(string, null)
    description        = optional(string, null)
    owner_key          = optional(string, null)
    owner_tag          = optional(string, null)
    annotations        = optional(map(string), {})
    tags               = optional(map(string), {})
    relation_to_application_epg = optional(object({
      application_epg_dn = string
    }), null)
  })

  validation {
    condition     = length(var.poe_interface_policy.name) >= 1 && length(var.poe_interface_policy.name) <= 64
    error_message = "poe_interface_policy.name must be 1-64 characters (the ACI managed-object name limit)."
  }

  validation {
    condition     = can(regex("^[a-zA-Z0-9_.:-]+$", var.poe_interface_policy.name))
    error_message = "poe_interface_policy.name may contain only letters, digits, and the characters _ . : - (ACI naming rules; no spaces)."
  }

  validation {
    condition     = contains(["disabled", "enabled"], var.poe_interface_policy.admin_state)
    error_message = "poe_interface_policy.admin_state must be one of: disabled, enabled."
  }

  validation {
    condition     = contains(["auto", "never", "static"], var.poe_interface_policy.host_mode)
    error_message = "poe_interface_policy.host_mode must be one of: auto, never, static."
  }

  validation {
    condition     = contains(["err-dis", "log", "none"], var.poe_interface_policy.policing_action)
    error_message = "poe_interface_policy.policing_action must be one of: err-dis, log, none."
  }

  validation {
    condition     = can(tonumber(var.poe_interface_policy.maximum_power)) && tonumber(var.poe_interface_policy.maximum_power) >= 4000 && tonumber(var.poe_interface_policy.maximum_power) <= 60000
    error_message = "poe_interface_policy.maximum_power must be a numeric string between 4000 and 60000 (milliwatts)."
  }
}

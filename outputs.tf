output "id" {
  description = <<-EOT
    Distinguished Name (DN) of the PoE interface policy — uni/infra/poeIfP-{name}.
    This is the primary cross-module reference: pass it into an interface policy
    group's PoE relation to apply this policy to a set of switch ports.
  EOT
  value       = aci_poe_interface_policy.this.id
}

output "name" {
  description = "The PoE interface policy name (poeIfPol.name)."
  value       = aci_poe_interface_policy.this.name
}

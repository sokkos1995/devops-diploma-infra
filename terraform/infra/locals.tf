locals {
  # Public half only. Committed so CI can apply the node group without a home directory.
  ssh_public_key = trimspace(file("${path.module}/ssh-public-key.pub"))
  dns_zone_fqdn  = trimsuffix(var.dns_zone, ".")
  app_fqdn = (
    var.app_hostname == "@" || var.app_hostname == "" || var.app_hostname == var.dns_zone
  ) ? local.dns_zone_fqdn : trimsuffix("${var.app_hostname}.${var.dns_zone}", ".")
}

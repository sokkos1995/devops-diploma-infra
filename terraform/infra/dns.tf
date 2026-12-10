resource "yandex_vpc_address" "ingress" {
  name = "${var.vpc_name}-ingress"

  external_ipv4_address {
    zone_id = var.subnets["d"].zone
  }
}

resource "yandex_dns_zone" "diploma" {
  name   = "${var.vpc_name}-public"
  zone   = var.dns_zone
  public = true
}

resource "yandex_dns_recordset" "app" {
  zone_id = yandex_dns_zone.diploma.id
  name    = var.app_hostname
  type    = "A"
  ttl     = 300
  data    = [yandex_vpc_address.ingress.external_ipv4_address[0].address]
}

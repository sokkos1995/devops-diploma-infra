resource "yandex_vpc_address" "ingress" {
  name = "${var.vpc_name}-ingress"

  external_ipv4_address {
    zone_id = var.subnets["d"].zone
  }
}

# Reuse the already-delegated public zone (netology-kdsoko.com).
data "yandex_dns_zone" "public" {
  name = var.dns_zone_name
}

resource "yandex_dns_recordset" "app" {
  zone_id = data.yandex_dns_zone.public.id
  name    = var.app_hostname
  type    = "A"
  ttl     = 300
  data    = [yandex_vpc_address.ingress.external_ipv4_address[0].address]
}

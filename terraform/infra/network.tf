resource "yandex_vpc_network" "diploma" {
  name = var.vpc_name
}

resource "yandex_vpc_subnet" "diploma" {
  for_each = var.subnets

  name           = "${var.vpc_name}-${each.key}"
  zone           = each.value.zone
  network_id     = yandex_vpc_network.diploma.id
  v4_cidr_blocks = [each.value.cidr]
}

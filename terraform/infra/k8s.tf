resource "yandex_kubernetes_cluster" "diploma" {
  name        = var.cluster_name
  description = "Diploma Managed Kubernetes cluster"
  network_id  = yandex_vpc_network.diploma.id

  service_account_id      = data.yandex_iam_service_account.k8s.id
  node_service_account_id = data.yandex_iam_service_account.k8s.id

  release_channel = "STABLE"

  # Tunnel mode does not reserve extra VPC subnets for pods and services.
  network_implementation {
    cilium {}
  }

  kms_provider {
    key_id = yandex_kms_symmetric_key.k8s.id
  }

  master {
    public_ip = true

    regional {
      region = "ru-central1"

      dynamic "location" {
        for_each = yandex_vpc_subnet.diploma
        content {
          zone      = location.value.zone
          subnet_id = location.value.id
        }
      }
    }

    maintenance_policy {
      auto_upgrade = true

      maintenance_window {
        day        = "saturday"
        start_time = "03:00"
        duration   = "3h"
      }
    }
  }
}

resource "yandex_kubernetes_node_group" "workers" {
  cluster_id  = yandex_kubernetes_cluster.diploma.id
  name        = "workers"
  description = "Preemptible workers for the diploma cluster"

  instance_template {
    platform_id = "standard-v3"

    resources {
      cores         = 4
      memory        = 8
      core_fraction = 50
    }

    boot_disk {
      type = "network-hdd"
      size = 32
    }

    scheduling_policy {
      preemptible = true
    }

    network_interface {
      nat = true
      # Only ru-central1-d has room for a 32 GB HDD. Zone a still rejects it, zone e has 20 GB and the API minimum is 30 GB.
      subnet_ids = [yandex_vpc_subnet.diploma["d"].id]
    }

    container_runtime {
      type = "containerd"
    }

    metadata = {
      ssh-keys = "ubuntu:${local.ssh_public_key}"
    }
  }

  # A second VM in zone d exceeds the core quota. Resize the existing node in place.
  deploy_policy {
    max_expansion   = 0
    max_unavailable = 1
  }

  scale_policy {
    fixed_scale {
      size = var.node_count
    }
  }

  allocation_policy {
    location {
      zone = yandex_vpc_subnet.diploma["d"].zone
    }
  }
}

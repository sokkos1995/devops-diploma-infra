data "yandex_iam_service_account" "k8s" {
  name = var.k8s_sa_name
}

resource "yandex_kms_symmetric_key" "k8s" {
  name              = "k8s-diploma"
  description       = "Encryption key for the diploma Kubernetes cluster"
  default_algorithm = "AES_128"
  rotation_period   = "8760h"
}

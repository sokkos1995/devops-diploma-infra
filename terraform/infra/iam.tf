data "yandex_iam_service_account" "k8s" {
  name = var.k8s_sa_name
}

data "yandex_kms_symmetric_key" "k8s" {
  name = "k8s-diploma"
}

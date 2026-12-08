locals {
  bucket_name = var.bucket_name != "" ? var.bucket_name : "diploma-tfstate-${var.folder_id}"
}

data "yandex_iam_service_account" "terraform" {
  name = var.sa_name
}

resource "yandex_iam_service_account_static_access_key" "tf" {
  service_account_id = data.yandex_iam_service_account.terraform.id
  description        = "Terraform state backend"
}

resource "yandex_storage_bucket" "tfstate" {
  bucket        = local.bucket_name
  force_destroy = true
}

resource "local_sensitive_file" "backend_hcl" {
  filename        = "${path.module}/../infra/backend.hcl"
  file_permission = "0600"
  content         = <<-EOT
    bucket     = "${yandex_storage_bucket.tfstate.bucket}"
    access_key = "${yandex_iam_service_account_static_access_key.tf.access_key}"
    secret_key = "${yandex_iam_service_account_static_access_key.tf.secret_key}"
  EOT
}


output "bucket" {
  description = "Object Storage bucket with the infra Terraform state"
  value       = yandex_storage_bucket.tfstate.bucket
}

output "service_account_id" {
  description = "Service account that Terraform and the cluster use"
  value       = data.yandex_iam_service_account.terraform.id
}

output "backend_config" {
  description = "Partial backend config for terraform init -backend-config"
  value       = abspath(local_sensitive_file.backend_hcl.filename)
}

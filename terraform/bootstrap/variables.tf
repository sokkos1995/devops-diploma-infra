variable "cloud_id" {
  type        = string
  default     = "b1g51e8snmd071om17j0"
  description = "Yandex Cloud catalog id"
}

variable "folder_id" {
  type        = string
  default     = "b1gkfhvrdn8er82j6v3s"
  description = "Yandex Cloud folder id"
}

variable "sa_key_file" {
  type        = string
  default     = "~/.authorized_key.json"
  description = "Authorized key of sokkos-netology. Created once; the same path is exported from the shell profile."
}

variable "sa_name" {
  type        = string
  default     = "sokkos-netology"
  description = "Service account for Terraform and the cluster. Folder role is editor, not admin."
}

variable "bucket_name" {
  type        = string
  default     = ""
  description = "State bucket name. Empty value uses diploma-tfstate-<folder_id>"
}

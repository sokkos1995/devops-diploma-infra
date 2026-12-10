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

variable "vpc_name" {
  type        = string
  default     = "diploma"
  description = "VPC network name"
}

variable "cluster_name" {
  type        = string
  default     = "diploma"
  description = "Managed Kubernetes cluster name"
}

variable "k8s_sa_name" {
  type        = string
  default     = "sokkos-netology"
  description = "Folder editor service account used by the cluster and node group"
}

variable "node_count" {
  type        = number
  default     = 1
  description = "Fixed size of the preemptible worker node group"
}

variable "subnets" {
  type = map(object({
    zone = string
    cidr = string
  }))
  default = {
    a = { zone = "ru-central1-a", cidr = "10.10.1.0/24" }
    d = { zone = "ru-central1-d", cidr = "10.10.3.0/24" }
    e = { zone = "ru-central1-e", cidr = "10.10.4.0/24" }
  }
  description = "Subnets for the regional master. Workers run only in d: a and e cannot fit a 32 GB HDD."
}

variable "dns_zone" {
  type        = string
  default     = "netology-kdsoko.com."
  description = "Delegated public Cloud DNS zone name (must end with a dot)"
}

variable "dns_zone_name" {
  type        = string
  default     = "hw03-zone"
  description = "Existing Yandex Cloud DNS zone resource name to attach the A record to"
}

variable "app_hostname" {
  type        = string
  default     = "diploma"
  description = "A-record label under dns_zone for the ingress LoadBalancer"
}

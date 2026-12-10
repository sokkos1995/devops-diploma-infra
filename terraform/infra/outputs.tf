output "cluster_id" {
  description = "Managed Kubernetes cluster id"
  value       = yandex_kubernetes_cluster.diploma.id
}

output "cluster_name" {
  description = "Managed Kubernetes cluster name"
  value       = yandex_kubernetes_cluster.diploma.name
}

output "master_public_ip" {
  description = "Public IPv4 of the Managed Kubernetes API endpoint"
  value       = yandex_kubernetes_cluster.diploma.master[0].external_v4_address
}

output "kubeconfig_command" {
  description = "Command that writes cluster credentials to ~/.kube/config"
  value       = "yc managed-kubernetes cluster get-credentials ${yandex_kubernetes_cluster.diploma.name} --external --force"
}

output "registry_id" {
  description = "Container Registry id. Image path is cr.yandex/<id>/home"
  value       = yandex_container_registry.app.id
}

output "ingress_public_ip" {
  description = "Static public IPv4 for ingress-nginx LoadBalancer"
  value       = yandex_vpc_address.ingress.external_ipv4_address[0].address
}

output "app_fqdn" {
  description = "Public FQDN for the app and Grafana (/grafana)"
  value       = local.app_fqdn
}

output "dns_zone_id" {
  description = "Cloud DNS public zone id"
  value       = data.yandex_dns_zone.public.id
}

output "dns_zone_ns" {
  description = "Public NS of Yandex Cloud DNS (use with dig @...)"
  value       = ["ns1.yandexcloud.net.", "ns2.yandexcloud.net."]
}

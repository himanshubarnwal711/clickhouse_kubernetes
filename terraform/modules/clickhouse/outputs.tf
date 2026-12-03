output "namespace" {
  description = "Namespace of the ClickHouse cluster."
  value       = kubernetes_namespace_v1.this.metadata[0].name
}

output "admin_secret_name" {
  description = "Kubernetes Secret holding the admin username and password."
  value       = kubernetes_secret_v1.admin.metadata[0].name
}

output "nlb_service_name" {
  description = "Service whose status holds the internal NLB DNS name."
  value       = "clickhouse-nlb"
}

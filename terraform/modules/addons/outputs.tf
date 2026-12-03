output "lb_controller_role_arn" {
  description = "IAM role ARN used by the AWS Load Balancer Controller."
  value       = module.lb_controller_irsa.iam_role_arn
}

output "cluster_autoscaler_role_arn" {
  description = "IAM role ARN used by the Cluster Autoscaler."
  value       = module.cluster_autoscaler_irsa.iam_role_arn
}

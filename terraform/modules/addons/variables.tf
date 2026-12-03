variable "cluster_name" {
  description = "EKS cluster name."
  type        = string
}

variable "region" {
  description = "AWS region."
  type        = string
}

variable "vpc_id" {
  description = "VPC ID (used by the AWS Load Balancer Controller)."
  type        = string
}

variable "oidc_provider_arn" {
  description = "OIDC provider ARN for IRSA."
  type        = string
}

variable "addon_versions" {
  description = "Pinned versions. cluster_autoscaler_image_tag must match the cluster's Kubernetes minor version."
  type = object({
    aws_lb_controller_chart      = string
    cluster_autoscaler_chart     = string
    cluster_autoscaler_image_tag = string
    metrics_server_chart         = string
  })
}

variable "node_selector" {
  description = "Node selector that pins add-on pods to the system node group."
  type        = map(string)
  default     = { role = "system" }
}

variable "tags" {
  description = "Tags applied to AWS resources."
  type        = map(string)
  default     = {}
}

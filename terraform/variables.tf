variable "region" {
  description = "AWS region."
  type        = string
  default     = "ap-south-1"
}

variable "environment" {
  description = "Environment name."
  type        = string
  default     = "prod"
}

variable "project" {
  description = "Project name, used as a prefix for resource names."
  type        = string
  default     = "clickhouse"
}

# ---------------- VPC ----------------
variable "vpc_cidr" {
  description = "VPC CIDR block (/16)."
  type        = string
  default     = "10.0.0.0/16"
}

variable "azs" {
  description = "Three availability zones in the region."
  type        = list(string)
  default     = ["ap-south-1a", "ap-south-1b", "ap-south-1c"]
}

variable "single_nat_gateway" {
  description = "Use a single NAT gateway (cheaper, not HA)."
  type        = bool
  default     = false
}

variable "flow_log_retention_days" {
  description = "VPC flow log retention in days."
  type        = number
  default     = 30
}

# ---------------- EKS ----------------
variable "cluster_name" {
  description = "EKS cluster name."
  type        = string
  default     = "clickhouse-prod"
}

variable "cluster_version" {
  description = "Kubernetes version for the EKS control plane."
  type        = string
  default     = "1.36"
}

variable "cluster_endpoint_public_access_cidrs" {
  description = "CIDRs allowed to reach the public EKS API endpoint. Restrict this to your office/VPN ranges where possible."
  type        = list(string)
  default     = ["0.0.0.0/0"]
}

variable "system_node_group" {
  description = "Node group for cluster add-ons (CoreDNS, ingress-nginx, operators, Keeper)."
  type = object({
    instance_types = list(string)
    min_size       = number
    max_size       = number
    desired_size   = number
  })
  default = {
    instance_types = ["m6i.large"]
    min_size       = 3
    max_size       = 6
    desired_size   = 3
  }
}

variable "clickhouse_node_group" {
  description = "Per-AZ node group settings for ClickHouse pods (one group is created per AZ)."
  type = object({
    instance_types = list(string)
    min_size       = number
    max_size       = number
    desired_size   = number
  })
  default = {
    instance_types = ["r6i.xlarge"]
    min_size       = 1
    max_size       = 6
    desired_size   = 2
  }
}

# ---------------- Add-ons ----------------
variable "addon_versions" {
  description = "Pinned Helm chart versions and the Cluster Autoscaler image tag (must match the cluster's Kubernetes minor version)."
  type = object({
    aws_lb_controller_chart      = string
    cluster_autoscaler_chart     = string
    cluster_autoscaler_image_tag = string
    metrics_server_chart         = string
  })
}

# ---------------- ClickHouse ----------------
variable "clickhouse" {
  description = "ClickHouse settings you are likely to change."
  type = object({
    operator_chart_version = string
    version                = string
    replicas_per_shard     = optional(number, 2)
  })
}

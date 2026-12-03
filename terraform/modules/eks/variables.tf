variable "cluster_name" {
  description = "EKS cluster name."
  type        = string
}

variable "cluster_version" {
  description = "Kubernetes version."
  type        = string
}

variable "vpc_id" {
  description = "VPC ID."
  type        = string
}

variable "private_subnet_ids" {
  description = "Private subnet IDs, ordered the same as var.azs."
  type        = list(string)
}

variable "azs" {
  description = "Availability zones, ordered the same as private_subnet_ids."
  type        = list(string)

  validation {
    condition     = length(var.azs) == 3
    error_message = "Exactly 3 availability zones are required."
  }
}

variable "endpoint_public_access" {
  description = "Expose the Kubernetes API publicly (restricted by CIDR)."
  type        = bool
  default     = true
}

variable "endpoint_public_access_cidrs" {
  description = "CIDRs allowed to reach the public API endpoint."
  type        = list(string)

  validation {
    condition     = alltrue([for c in var.endpoint_public_access_cidrs : can(cidrhost(c, 0))])
    error_message = "Every entry must be a valid CIDR (e.g. 203.0.113.10/32)."
  }
}

variable "cluster_log_types" {
  description = "Control plane log types sent to CloudWatch."
  type        = list(string)
  default     = ["api", "audit", "authenticator", "controllerManager", "scheduler"]
}

variable "log_retention_days" {
  description = "Retention for control plane logs."
  type        = number
  default     = 90
}

variable "root_volume_size_gb" {
  description = "Root EBS volume size for worker nodes (not the ClickHouse data volumes)."
  type        = number
  default     = 50
}

variable "system_node_group" {
  description = "System node group sizing."
  type = object({
    instance_types = list(string)
    min_size       = number
    max_size       = number
    desired_size   = number
  })
}

variable "clickhouse_node_group" {
  description = "Per-AZ ClickHouse node group sizing."
  type = object({
    instance_types = list(string)
    min_size       = number
    max_size       = number
    desired_size   = number
  })
}

variable "tags" {
  description = "Tags applied to all resources."
  type        = map(string)
  default     = {}
}

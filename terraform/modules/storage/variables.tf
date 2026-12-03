variable "cluster_name" {
  description = "EKS cluster name."
  type        = string
}

variable "oidc_provider" {
  description = "OIDC issuer URL without https:// (used in the IRSA trust policy)."
  type        = string
}

variable "oidc_provider_arn" {
  description = "OIDC provider ARN."
  type        = string
}

variable "storage_class_name" {
  description = "Name of the gp3 StorageClass."
  type        = string
  default     = "gp3"
}

variable "make_default_storage_class" {
  description = "Make the gp3 class the cluster default and unset the default flag on gp2."
  type        = bool
  default     = true
}

variable "reclaim_policy" {
  description = "Retain keeps the EBS volume if the PVC is deleted (safer for databases)."
  type        = string
  default     = "Retain"

  validation {
    condition     = contains(["Retain", "Delete"], var.reclaim_policy)
    error_message = "reclaim_policy must be Retain or Delete."
  }
}

variable "volume_iops" {
  description = "Provisioned IOPS for gp3 volumes (3000 is the free baseline)."
  type        = number
  default     = 3000
}

variable "volume_throughput" {
  description = "Provisioned throughput in MiB/s for gp3 volumes (125 is the free baseline)."
  type        = number
  default     = 125
}

variable "filesystem_type" {
  description = "Filesystem for new volumes."
  type        = string
  default     = "ext4"
}

variable "tags" {
  description = "Tags applied to AWS resources."
  type        = map(string)
  default     = {}
}

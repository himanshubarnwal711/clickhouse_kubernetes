variable "namespace" {
  description = "Namespace for ClickHouse and Keeper."
  type        = string
  default     = "clickhouse"
}

variable "azs" {
  description = "Availability zones (must match the node groups' zones)."
  type        = list(string)
}

variable "allowed_client_cidrs" {
  description = "CIDRs allowed to reach the internal NLB and to log in as the admin user."
  type        = list(string)
}

variable "storage_class_name" {
  description = "StorageClass for ClickHouse and Keeper volumes."
  type        = string
}

variable "operator_chart_version" {
  description = "Altinity clickhouse operator Helm chart version."
  type        = string
}

variable "clickhouse_version" {
  description = "ClickHouse image tag, used for both the server and Keeper (e.g. an LTS release)."
  type        = string
}

variable "shards" {
  description = "Number of shards (fixed; changing it does not rebalance existing data)."
  type        = number
  default     = 5
}

variable "replicas_per_shard" {
  description = "Replicas per shard. Raise deliberately to scale; lowering needs manual cleanup."
  type        = number
  default     = 2

  validation {
    condition     = var.replicas_per_shard >= 2 && var.replicas_per_shard <= 4
    error_message = "replicas_per_shard must be between 2 and 4."
  }
}

variable "keeper_replicas" {
  description = "Keeper ensemble size (odd number)."
  type        = number
  default     = 3

  validation {
    condition     = contains([3, 5], var.keeper_replicas)
    error_message = "keeper_replicas must be 3 or 5."
  }
}

variable "data_volume_size" {
  description = "EBS volume size per ClickHouse pod."
  type        = string
  default     = "100Gi"
}

variable "keeper_volume_size" {
  description = "EBS volume size per Keeper pod."
  type        = string
  default     = "10Gi"
}

variable "clickhouse_resources" {
  description = "Resources for each ClickHouse pod. Memory request = limit avoids OOM surprises."
  type = object({
    requests = map(string)
    limits   = map(string)
  })
  default = {
    requests = { cpu = "1500m", memory = "12Gi" }
    limits   = { memory = "12Gi" }
  }
}

variable "keeper_resources" {
  description = "Resources for each Keeper pod."
  type = object({
    requests = map(string)
    limits   = map(string)
  })
  default = {
    requests = { cpu = "250m", memory = "1Gi" }
    limits   = { memory = "1Gi" }
  }
}

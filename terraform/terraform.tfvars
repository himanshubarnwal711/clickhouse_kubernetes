region      = "ap-south-1"
environment = "prod"
project     = "clickhouse"

vpc_cidr = "10.0.0.0/16"
azs      = ["ap-south-1a", "ap-south-1b", "ap-south-1c"]

single_nat_gateway      = false
flow_log_retention_days = 30

cluster_name    = "clickhouse-prod"
cluster_version = "1.36"

addon_versions = {
  aws_lb_controller_chart      = "3.7.0"
  cluster_autoscaler_chart     = "9.61.0"
  cluster_autoscaler_image_tag = "v1.36.1"
  metrics_server_chart         = "3.14.0"
}

clickhouse = {
  operator_chart_version = "0.27.4"
  version                = "26.8.49.6" # ClickHouse 26.8 LTS
  replicas_per_shard     = 2
}

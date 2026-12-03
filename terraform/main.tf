locals {
  name = "${var.project}-${var.environment}"

  common_tags = {
    Project     = var.project
    Environment = var.environment
    ManagedBy   = "terraform"
  }
}

module "vpc" {
  source = "./modules/vpc"

  name                    = local.name
  cluster_name            = var.cluster_name
  vpc_cidr                = var.vpc_cidr
  azs                     = var.azs
  single_nat_gateway      = var.single_nat_gateway
  flow_log_retention_days = var.flow_log_retention_days
  tags                    = local.common_tags
}

module "eks" {
  source = "./modules/eks"

  cluster_name       = var.cluster_name
  cluster_version    = var.cluster_version
  vpc_id             = module.vpc.vpc_id
  private_subnet_ids = module.vpc.private_subnet_ids
  azs                = var.azs

  endpoint_public_access_cidrs = var.cluster_endpoint_public_access_cidrs
  system_node_group            = var.system_node_group
  clickhouse_node_group        = var.clickhouse_node_group
  tags                         = local.common_tags

  # Wait for the entire VPC (NAT gateways + routes), not just the subnet IDs,
  # so nodes have internet egress the moment they boot.
  depends_on = [module.vpc]
}


module "storage" {
  source = "./modules/storage"

  cluster_name      = module.eks.cluster_name
  oidc_provider     = module.eks.oidc_provider
  oidc_provider_arn = module.eks.oidc_provider_arn
  tags              = local.common_tags

  depends_on = [module.eks]
}


module "addons" {
  source = "./modules/addons"

  cluster_name      = module.eks.cluster_name
  region            = var.region
  vpc_id            = module.vpc.vpc_id
  oidc_provider_arn = module.eks.oidc_provider_arn
  addon_versions    = var.addon_versions
  tags              = local.common_tags

  depends_on = [module.storage]
}

module "clickhouse" {
  source = "./modules/clickhouse"

  azs                    = var.azs
  allowed_client_cidrs   = [var.vpc_cidr]
  storage_class_name     = module.storage.storage_class_name
  operator_chart_version = var.clickhouse.operator_chart_version
  clickhouse_version     = var.clickhouse.version
  replicas_per_shard     = var.clickhouse.replicas_per_shard

  # The Load Balancer Controller must be running before the NLB Service is created.
  depends_on = [module.addons]
}

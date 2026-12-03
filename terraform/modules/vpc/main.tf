locals {
  # Private subnets: /20 (4091 usable IPs each) - EKS nodes + pods (VPC CNI) live here.
  # Public subnets:  /24 - only NAT gateways (and nothing else) live here.
  private_subnets = [for i, _ in var.azs : cidrsubnet(var.vpc_cidr, 4, i)]
  public_subnets  = [for i, _ in var.azs : cidrsubnet(var.vpc_cidr, 8, 240 + i)]
}

module "vpc" {
  source  = "terraform-aws-modules/vpc/aws"
  version = "~> 5.21"

  name = var.name
  cidr = var.vpc_cidr
  azs  = var.azs

  private_subnets = local.private_subnets
  public_subnets  = local.public_subnets

  # One NAT gateway per AZ so an AZ outage does not cut egress for the others.
  enable_nat_gateway     = true
  single_nat_gateway     = var.single_nat_gateway
  one_nat_gateway_per_az = !var.single_nat_gateway

  enable_dns_hostnames = true
  enable_dns_support   = true

  # Lock down the default SG/NACL so nothing accidentally uses them.
  manage_default_security_group  = true
  default_security_group_ingress = []
  default_security_group_egress  = []

  # Flow logs
  enable_flow_log                                 = var.enable_flow_logs
  create_flow_log_cloudwatch_log_group            = var.enable_flow_logs
  create_flow_log_cloudwatch_iam_role             = var.enable_flow_logs
  flow_log_cloudwatch_log_group_retention_in_days = var.flow_log_retention_days
  flow_log_max_aggregation_interval               = 60

  # Subnet tags required for Kubernetes / AWS Load Balancer Controller discovery
  public_subnet_tags = {
    "kubernetes.io/role/elb"                    = "1"
    "kubernetes.io/cluster/${var.cluster_name}" = "shared"
    "Tier"                                      = "public"
  }

  private_subnet_tags = {
    "kubernetes.io/role/internal-elb"           = "1" # internal NLB lands here
    "kubernetes.io/cluster/${var.cluster_name}" = "shared"
    "Tier"                                      = "private"
  }

  tags = var.tags
}

# Free S3 gateway endpoint: keeps S3 traffic (image layers, backups) off the NAT gateways.
resource "aws_vpc_endpoint" "s3" {
  vpc_id            = module.vpc.vpc_id
  service_name      = "com.amazonaws.${data.aws_region.current.name}.s3"
  vpc_endpoint_type = "Gateway"

  route_table_ids = concat(
    module.vpc.private_route_table_ids,
    module.vpc.public_route_table_ids,
  )

  tags = merge(var.tags, { Name = "${var.name}-s3" })
}

data "aws_region" "current" {}

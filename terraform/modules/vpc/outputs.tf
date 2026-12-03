output "vpc_id" {
  description = "ID of the VPC."
  value       = module.vpc.vpc_id
}

output "vpc_cidr_block" {
  description = "CIDR block of the VPC."
  value       = module.vpc.vpc_cidr_block
}

output "private_subnet_ids" {
  description = "Private subnet IDs (one per AZ) for EKS nodes and internal load balancers."
  value       = module.vpc.private_subnets
}

output "public_subnet_ids" {
  description = "Public subnet IDs (one per AZ) hosting the NAT gateways."
  value       = module.vpc.public_subnets
}

output "private_subnet_cidrs" {
  description = "Private subnet CIDR blocks."
  value       = module.vpc.private_subnets_cidr_blocks
}

output "nat_public_ips" {
  description = "Elastic IPs of the NAT gateways (useful for allow-listing egress)."
  value       = module.vpc.nat_public_ips
}

output "azs" {
  description = "Availability zones used."
  value       = module.vpc.azs
}

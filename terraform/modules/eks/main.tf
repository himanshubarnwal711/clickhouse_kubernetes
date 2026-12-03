locals {
  # Tags that let Cluster Autoscaler discover these node groups' ASGs.
  autoscaler_tags = {
    "k8s.io/cluster-autoscaler/enabled"             = "true"
    "k8s.io/cluster-autoscaler/${var.cluster_name}" = "owned"
  }

  # Spans all 3 AZs. Hosts add-ons, ingress-nginx, operators and Keeper.
  system_node_group = {
    system = {
      subnet_ids     = var.private_subnet_ids
      instance_types = var.system_node_group.instance_types
      min_size       = var.system_node_group.min_size
      max_size       = var.system_node_group.max_size
      desired_size   = var.system_node_group.desired_size
      labels         = { role = "system" }
      tags           = local.autoscaler_tags
    }
  }

  # One node group per AZ. EBS volumes are bound to a single AZ, so each AZ needs
  # its own capacity for a pod and its volume to reschedule and scale correctly.
  clickhouse_node_groups = {
    for i, az in var.azs : "clickhouse-${az}" => {
      subnet_ids     = [var.private_subnet_ids[i]]
      instance_types = var.clickhouse_node_group.instance_types
      min_size       = var.clickhouse_node_group.min_size
      max_size       = var.clickhouse_node_group.max_size
      desired_size   = var.clickhouse_node_group.desired_size
      labels         = { role = "clickhouse" }
      taints = {
        dedicated = {
          key    = "dedicated"
          value  = "clickhouse"
          effect = "NO_SCHEDULE"
        }
      }
      tags = local.autoscaler_tags
    }
  }
}

module "eks" {
  source  = "terraform-aws-modules/eks/aws"
  version = "~> 20.37"

  cluster_name    = var.cluster_name
  cluster_version = var.cluster_version

  vpc_id                   = var.vpc_id
  subnet_ids               = var.private_subnet_ids
  control_plane_subnet_ids = var.private_subnet_ids

  # API endpoint: private for in-VPC access, public restricted to allowed CIDRs.
  cluster_endpoint_private_access      = true
  cluster_endpoint_public_access       = var.endpoint_public_access
  cluster_endpoint_public_access_cidrs = var.endpoint_public_access_cidrs

  # Access via EKS access entries; the creator of the cluster gets admin.
  enable_cluster_creator_admin_permissions = true

  # IAM Roles for Service Accounts (used by EBS CSI, LB controller, autoscaler).
  enable_irsa = true

  # Envelope-encrypt Kubernetes secrets with a rotating KMS key.
  create_kms_key            = true
  enable_kms_key_rotation   = true
  cluster_encryption_config = { resources = ["secrets"] }

  cluster_enabled_log_types              = var.cluster_log_types
  cloudwatch_log_group_retention_in_days = var.log_retention_days

  cluster_addons = {
    vpc-cni                = { most_recent = true, before_compute = true }
    kube-proxy             = { most_recent = true, before_compute = true }
    eks-pod-identity-agent = { most_recent = true, before_compute = true }
    coredns                = { most_recent = true }
  }

  eks_managed_node_group_defaults = {
    ami_type = "AL2023_x86_64_STANDARD"

    # Shell access through SSM Session Manager; no SSH keys or open ports.
    iam_role_additional_policies = {
      ssm = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
    }

    # IMDSv2 only.
    metadata_options = {
      http_endpoint               = "enabled"
      http_tokens                 = "required"
      http_put_response_hop_limit = 2
    }

    block_device_mappings = {
      xvda = {
        device_name = "/dev/xvda"
        ebs = {
          volume_size           = var.root_volume_size_gb
          volume_type           = "gp3"
          encrypted             = true
          delete_on_termination = true
        }
      }
    }
  }

  eks_managed_node_groups = merge(local.system_node_group, local.clickhouse_node_groups)

  tags = var.tags
}

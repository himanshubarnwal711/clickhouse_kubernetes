locals {
  ebs_csi_namespace       = "kube-system"
  ebs_csi_service_account = "ebs-csi-controller-sa"
}

# ---------------------------------------------------------------------------
# IAM role for the EBS CSI controller (IRSA)
# ---------------------------------------------------------------------------
data "aws_iam_policy_document" "ebs_csi_assume_role" {
  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRoleWithWebIdentity"]

    principals {
      type        = "Federated"
      identifiers = [var.oidc_provider_arn]
    }

    condition {
      test     = "StringEquals"
      variable = "${var.oidc_provider}:sub"
      values   = ["system:serviceaccount:${local.ebs_csi_namespace}:${local.ebs_csi_service_account}"]
    }

    condition {
      test     = "StringEquals"
      variable = "${var.oidc_provider}:aud"
      values   = ["sts.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "ebs_csi" {
  name               = "${var.cluster_name}-ebs-csi"
  assume_role_policy = data.aws_iam_policy_document.ebs_csi_assume_role.json
  tags               = var.tags
}

resource "aws_iam_role_policy_attachment" "ebs_csi" {
  role       = aws_iam_role.ebs_csi.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonEBSCSIDriverPolicy"
}

# ---------------------------------------------------------------------------
# EBS CSI driver (EKS managed add-on)
# ---------------------------------------------------------------------------
resource "aws_eks_addon" "ebs_csi" {
  cluster_name             = var.cluster_name
  addon_name               = "aws-ebs-csi-driver"
  service_account_role_arn = aws_iam_role.ebs_csi.arn

  resolve_conflicts_on_create = "OVERWRITE"
  resolve_conflicts_on_update = "OVERWRITE"

  # The node daemonset must run on the tainted ClickHouse nodes, otherwise
  # volumes cannot be attached to ClickHouse pods.
  configuration_values = jsonencode({
    node = {
      tolerateAllTaints = true
    }
  })

  tags = var.tags

  depends_on = [aws_iam_role_policy_attachment.ebs_csi]
}

# ---------------------------------------------------------------------------
# gp3 StorageClass
# ---------------------------------------------------------------------------
resource "kubernetes_storage_class_v1" "gp3" {
  metadata {
    name = var.storage_class_name

    annotations = {
      "storageclass.kubernetes.io/is-default-class" = tostring(var.make_default_storage_class)
    }
  }

  storage_provisioner    = "ebs.csi.aws.com"
  reclaim_policy         = var.reclaim_policy
  volume_binding_mode    = "WaitForFirstConsumer" # create the volume in the pod's AZ
  allow_volume_expansion = true

  parameters = {
    type       = "gp3"
    encrypted  = "true"
    fsType     = var.filesystem_type
    iops       = tostring(var.volume_iops)
    throughput = tostring(var.volume_throughput)
  }

  depends_on = [aws_eks_addon.ebs_csi]
}

# EKS ships a gp2 class marked as default. Unset it so only one default exists.
resource "kubernetes_annotations" "gp2_not_default" {
  count = var.make_default_storage_class ? 1 : 0

  api_version = "storage.k8s.io/v1"
  kind        = "StorageClass"
  force       = true

  metadata {
    name = "gp2"
  }

  annotations = {
    "storageclass.kubernetes.io/is-default-class" = "false"
  }

  depends_on = [kubernetes_storage_class_v1.gp3]
}

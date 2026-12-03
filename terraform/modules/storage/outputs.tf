output "storage_class_name" {
  description = "Name of the gp3 StorageClass to use in PVC templates."
  value       = kubernetes_storage_class_v1.gp3.metadata[0].name
}

output "ebs_csi_role_arn" {
  description = "IAM role ARN used by the EBS CSI controller."
  value       = aws_iam_role.ebs_csi.arn
}

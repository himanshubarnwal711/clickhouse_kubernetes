locals {
  chart_dir = "${path.module}/chart"

  # Helm does not notice edits to a local chart's templates; this checksum
  # changes with any chart file, which forces a new release revision.
  chart_checksum = sha1(join("", [
    for f in sort(fileset(local.chart_dir, "**")) : filesha1("${local.chart_dir}/${f}")
  ]))
}

resource "kubernetes_namespace_v1" "this" {
  metadata {
    name = var.namespace
  }
}

# ---------------------------------------------------------------------------
# Altinity ClickHouse operator
# ---------------------------------------------------------------------------
resource "helm_release" "operator" {
  name             = "clickhouse-operator"
  namespace        = "clickhouse-operator"
  create_namespace = true
  repository       = "https://helm.altinity.com"
  chart            = "altinity-clickhouse-operator"
  version          = var.operator_chart_version

  atomic  = true
  timeout = 600

  values = [yamlencode({
    nodeSelector = { role = "system" }

    # Without this the operator only watches its own namespace and silently
    # ignores ClickHouseInstallations anywhere else.
    watchNamespaces = [var.namespace]
  })]
}

# ---------------------------------------------------------------------------
# Admin credentials
# ---------------------------------------------------------------------------
resource "random_password" "admin" {
  length  = 32
  special = false
}

resource "kubernetes_secret_v1" "admin" {
  metadata {
    name      = "clickhouse-admin"
    namespace = kubernetes_namespace_v1.this.metadata[0].name
  }

  data = {
    username = "admin"
    password = random_password.admin.result
  }
}

# ---------------------------------------------------------------------------
# Keeper + ClickHouse cluster (local chart with the operator's custom resources)
# ---------------------------------------------------------------------------
resource "helm_release" "cluster" {
  name      = "clickhouse"
  namespace = kubernetes_namespace_v1.this.metadata[0].name
  chart     = local.chart_dir

  atomic  = true
  timeout = 600

  values = [yamlencode({
    storageClassName = var.storage_class_name
    azs              = var.azs
    chartChecksum    = local.chart_checksum

    keeper = {
      replicas   = var.keeper_replicas
      version    = var.clickhouse_version
      volumeSize = var.keeper_volume_size
      resources  = var.keeper_resources
    }

    clickhouse = {
      version             = var.clickhouse_version
      shards              = var.shards
      replicasPerShard    = var.replicas_per_shard
      dataVolumeSize      = var.data_volume_size
      adminPasswordSha256 = sha256(random_password.admin.result)
      allowedClientCidrs  = var.allowed_client_cidrs
      resources           = var.clickhouse_resources
    }
  })]

  # CRDs must exist before the custom resources are applied.
  depends_on = [helm_release.operator]
}

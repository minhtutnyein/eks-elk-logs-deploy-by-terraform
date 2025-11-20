# Create logging namespace
resource "kubernetes_namespace" "logging" {
  metadata {
    name = var.logging_namespace
  }
}

# Add Elastic Helm repository
resource "helm_release" "elasticsearch" {
  name       = "elasticsearch"
  repository = "https://helm.elastic.co"
  chart      = "elasticsearch"
  namespace  = kubernetes_namespace.logging.metadata[0].name
  version    = var.elastic_helm_chart_version != "" ? var.elastic_helm_chart_version : null

  set {
    name  = "replicas"
    value = var.elasticsearch_replicas
  }

  set {
    name  = "volumeClaimTemplate.storageClassName"
    value = var.elasticsearch_storage_class
  }

  set {
    name  = "persistence.labels.enabled"
    value = "true"
  }

  depends_on = [
    kubernetes_namespace.logging,
    aws_eks_addon.ebs_csi_driver
  ]

  # Wait for Elasticsearch to be ready before proceeding
  wait          = true
  wait_for_jobs = true
  timeout       = 600
}

# Retrieve Elasticsearch password from Kubernetes secret
data "kubernetes_secret" "elasticsearch_credentials" {
  metadata {
    name      = "elasticsearch-master-credentials"
    namespace = kubernetes_namespace.logging.metadata[0].name
  }

  depends_on = [helm_release.elasticsearch]
}

# Deploy Kibana with LoadBalancer
resource "helm_release" "kibana" {
  name       = "kibana"
  repository = "https://helm.elastic.co"
  chart      = "kibana"
  namespace  = kubernetes_namespace.logging.metadata[0].name
  version    = var.kibana_helm_chart_version != "" ? var.kibana_helm_chart_version : null

  set {
    name  = "service.type"
    value = var.kibana_service_type
  }

  depends_on = [
    helm_release.elasticsearch
  ]

  wait          = true
  wait_for_jobs = true
  timeout       = 600

  lifecycle {
    ignore_changes = [
      version
    ]
  }
}

# Data source to retrieve Kibana LoadBalancer hostname
data "kubernetes_service" "kibana" {
  metadata {
    name      = "kibana-kibana"
    namespace = kubernetes_namespace.logging.metadata[0].name
  }

  depends_on = [helm_release.kibana]
}

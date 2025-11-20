# Deploy Fluent Bit with custom values
resource "helm_release" "fluent_bit" {
  name       = "fluent-bit"
  repository = "https://fluent.github.io/helm-charts"
  chart      = "fluent-bit"
  namespace  = kubernetes_namespace.logging.metadata[0].name
  version    = var.fluentbit_helm_chart_version != "" ? var.fluentbit_helm_chart_version : null

  values = [
    templatefile("${path.module}/helm-values/fluentbit-values.yaml", {
      ELASTICSEARCH_PASSWORD = data.kubernetes_secret.elasticsearch_credentials.data["password"]
    })
  ]

  depends_on = [
    helm_release.elasticsearch,
    data.kubernetes_secret.elasticsearch_credentials
  ]

  wait          = true
  wait_for_jobs = true
  timeout       = 600
}

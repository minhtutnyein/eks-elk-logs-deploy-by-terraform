output "elasticsearch_endpoint" {
  description = "Elasticsearch cluster endpoint"
  value       = "elasticsearch-master.${var.logging_namespace}.svc.cluster.local:9200"
}

output "elasticsearch_password" {
  description = "Elasticsearch elastic user password"
  value       = data.kubernetes_secret.elasticsearch_credentials.data["password"]
  sensitive   = true
}

output "kibana_loadbalancer_hostname" {
  description = "Kibana LoadBalancer hostname"
  value       = try(data.kubernetes_service.kibana.status[0].load_balancer[0].ingress[0].hostname, "Pending...")
}

output "kibana_loadbalancer_ip" {
  description = "Kibana LoadBalancer IP (if using IP instead of hostname)"
  value       = try(data.kubernetes_service.kibana.status[0].load_balancer[0].ingress[0].ip, "N/A")
}

output "kibana_url" {
  description = "Kibana access URL"
  value       = "http://${try(data.kubernetes_service.kibana.status[0].load_balancer[0].ingress[0].hostname, data.kubernetes_service.kibana.status[0].load_balancer[0].ingress[0].ip, "pending")}:5601"
}

output "logging_namespace" {
  description = "Kubernetes namespace for logging stack"
  value       = kubernetes_namespace.logging.metadata[0].name
}

output "ebs_csi_driver_role_arn" {
  description = "IAM role ARN for EBS CSI driver"
  value       = var.create_eks_cluster ? aws_iam_role.ebs_csi_driver[0].arn : "N/A - using existing cluster"
}

output "deployment_commands" {
  description = "Useful commands for managing the ELK stack"
  value       = <<-EOT
    # Retrieve Elasticsearch password
    kubectl get secrets -n ${var.logging_namespace} elasticsearch-master-credentials -ojsonpath='{.data.password}' | base64 -d

    # Check Elasticsearch pods
    kubectl get pods -n ${var.logging_namespace} -l app=elasticsearch-master

    # Check Kibana pods
    kubectl get pods -n ${var.logging_namespace} -l app=kibana

    # Check Fluent Bit pods
    kubectl get pods -n ${var.logging_namespace} -l app.kubernetes.io/name=fluent-bit

    # Test Elasticsearch cluster health
    kubectl exec -n ${var.logging_namespace} elasticsearch-master-0 -- curl -k -u elastic:$(kubectl get secrets -n ${var.logging_namespace} elasticsearch-master-credentials -ojsonpath='{.data.password}' | base64 -d) https://localhost:9200/_cluster/health?pretty

    # View Fluent Bit logs
    kubectl logs -n ${var.logging_namespace} -l app.kubernetes.io/name=fluent-bit --tail=50

    # Port forward to Kibana (alternative to LoadBalancer)
    kubectl port-forward -n ${var.logging_namespace} svc/kibana-kibana 5601:5601
  EOT
}

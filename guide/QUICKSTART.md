# ELK Stack Terraform Deployment - Quick Reference

## Quick Start

```bash
cd /home/michale/eks-elk-terraform
./apply.sh
```

## Access Kibana

```bash
# Get URL
terraform output kibana_url

# Get password
terraform output -raw elasticsearch_password
```

Login: `elastic` / (password from above)

## Check Status

```bash
kubectl get pods -n logging
kubectl get svc -n logging
```

## View Logs

```bash
# Fluent Bit logs
kubectl logs -n logging -l app.kubernetes.io/name=fluent-bit --tail=50

# Elasticsearch logs
kubectl logs -n logging elasticsearch-master-0

# Kibana logs
kubectl logs -n logging -l app=kibana
```

## Test Elasticsearch

```bash
kubectl exec -n logging elasticsearch-master-0 -- \
  curl -k -u elastic:$(terraform output -raw elasticsearch_password) \
  https://localhost:9200/_cluster/health?pretty
```

## Cleanup

```bash
./destroy.sh
```

## Troubleshooting

### Kibana LoadBalancer Pending
Wait 3-5 minutes, or use port-forward:
```bash
kubectl port-forward -n logging svc/kibana-kibana 5601:5601
```

### No Logs in Kibana
1. Create index pattern: `logstash-*`
2. Generate test logs:
```bash
kubectl run test --image=busybox -- sh -c "while true; do echo 'Test'; sleep 5; done"
```

### Re-deploy Component
```bash
# Example: Re-deploy Fluent Bit
terraform taint helm_release.fluent_bit
terraform apply
```

## Architecture

```
EKS Cluster
└── Logging Namespace
    ├── Elasticsearch (StatefulSet) - Port 9200
    ├── Kibana (Deployment + LoadBalancer) - Port 5601
    └── Fluent Bit (DaemonSet) - Collects logs from all pods
```

## Files

- `main.tf` - EKS, OIDC, EBS CSI driver
- `elasticsearch.tf` - Elasticsearch deployment
- `kibana.tf` - Kibana deployment
- `fluentbit.tf` - Fluent Bit deployment
- `variables.tf` - Input variables
- `terraform.tfvars` - Configuration values
- `outputs.tf` - Output values
- `helm-values/fluentbit-values.yaml` - Fluent Bit configuration

## Customization

Edit `terraform.tfvars`:
- Change region, cluster name, profile
- Adjust Elasticsearch replicas
- Change storage class or size
- Enable/disable features

Edit `helm-values/fluentbit-values.yaml`:
- Modify log collection paths
- Add custom filters
- Change output configuration
- Adjust resource limits

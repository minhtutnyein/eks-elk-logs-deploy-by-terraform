# ELK Stack for EKS - Terraform Deployment

Complete Infrastructure as Code (IaC) solution for deploying the Elastic Stack (Elasticsearch, Logstash/Fluent Bit, Kibana) on Amazon EKS for centralized logging and monitoring.

## Architecture Overview
![alt text](assets/eks-elk-terraform.png)

![alt text](assets/amazonEks.png)
![alt text](assets/EKS_MASTER_DASHBOARD.png)
![alt text](assets/EKS_MASTER_VISUALIZE.png)

## Components

### 1. **Elasticsearch**
- **Purpose**: Central log storage and search engine
- **Configuration**: 
  - 1 replica (adjustable via variables)
  - Persistent storage using EBS (gp2)
  - Secure HTTPS with authentication
  - Deployed as StatefulSet

### 2. **Kibana**
- **Purpose**: Web UI for log visualization and analysis
- **Configuration**:
  - LoadBalancer service type
  - Connects to Elasticsearch cluster
  - Authentication required (elastic user)

### 3. **Fluent Bit**
- **Purpose**: Lightweight log collector and forwarder
- **Configuration**:
  - DaemonSet (runs on all nodes)
  - Collects logs from:
    - All container logs (`/var/log/containers/*.log`)
    - Kubelet systemd logs
  - Filters and enriches logs with Kubernetes metadata
  - Lua script for custom index naming
  - Sends logs to Elasticsearch

### 4. **EBS CSI Driver**
- **Purpose**: Enables persistent volume provisioning
- **Configuration**:
  - IRSA (IAM Roles for Service Accounts)
  - Managed EKS addon

## Features

✅ **Fully Automated**: One-command deployment with Terraform  
✅ **Production Ready**: Includes RBAC, security best practices  
✅ **Scalable**: Adjustable replicas and storage  
✅ **Customizable**: Extensive variables and Helm values  
✅ **Secure**: TLS encryption, authentication required  
✅ **Efficient**: Fluent Bit (lightweight) instead of Logstash  
✅ **Kubernetes Native**: Uses official Elastic Helm charts  
✅ **Log Filtering**: Excludes logging namespace (avoids loops)  
✅ **Custom Indexing**: Lua script for namespace/container-based indices  

## Prerequisites

1. **AWS Account** with appropriate permissions
2. **Existing EKS Cluster** (cluster name: `<EKS_CLUSTER_NAME`)
3. **AWS CLI** configured with profile `<AWS_CLI_PROFILE_NAME`
4. **kubectl** configured for your EKS cluster
5. **Terraform** >= 1.0
6. **Helm** (used by Terraform provider)

### Configure kubectl for EKS

```bash
aws eks update-kubeconfig \
  --region ap-northeast-1 \
  --name <EKS_CLUSTER_NAME> \
  --profile <AWS_CLI_PROFILE>
```

## Quick Start

### 1. Clone/Navigate to Directory

```bash
cd /home/michale/eks-elk-terraform
```

### 2. Review Configuration

Edit `terraform.tfvars` if needed:

```hcl
aws_region     = "<AWS_REGION>"
cluster_name   = "<EKS_CLUSTER_NAME>"
aws_profile    = "<AWS_CLI_PROFILE>"

logging_namespace = "logging"

elasticsearch_replicas       = 1
elasticsearch_storage_class  = "gp2"

kibana_service_type = "LoadBalancer"
```

### 3. Deploy

```bash
chmod +x apply.sh
./apply.sh
```

The script will:
- Initialize Terraform
- Validate configuration
- Show deployment plan
- Deploy ELK stack
- Display access information

### 4. Access Kibana

After deployment completes:

```bash
# Get Kibana URL
terraform output kibana_url

# Get Elasticsearch password
terraform output -raw elasticsearch_password
```

**Login Credentials:**
- Username: `elastic`
- Password: (from terraform output)

## Manual Deployment Steps

If you prefer manual control:

### Initialize Terraform

```bash
terraform init
```

### Plan Deployment

```bash
terraform plan
```

### Apply Configuration

```bash
terraform apply
```

### Retrieve Outputs

```bash
# All outputs
terraform output

# Elasticsearch password
terraform output -raw elasticsearch_password

# Kibana URL
terraform output -raw kibana_url

# Useful commands
terraform output -raw deployment_commands
```

## Verification

### Check Elasticsearch Health

```bash
kubectl exec -n logging elasticsearch-master-0 -- \
  curl -k -u elastic:$(terraform output -raw elasticsearch_password) \
  https://localhost:9200/_cluster/health?pretty
```

Expected output:
```json
{
  "cluster_name" : "elasticsearch",
  "status" : "green",
  "number_of_nodes" : 1
}
```

### Check All Pods

```bash
kubectl get pods -n logging
```

Expected output:
```
NAME                             READY   STATUS    RESTARTS   AGE
elasticsearch-master-0           1/1     Running   0          5m
kibana-kibana-xxxxxxxxxx-xxxxx   1/1     Running   0          4m
fluent-bit-xxxxx                 1/1     Running   0          3m
fluent-bit-xxxxx                 1/1     Running   0          3m
```
### Get the elasticsearch password
```bash
kubectl get secrets -n logging elasticsearch-master-credentials -ojsonpath='{.data.password}' | base64 -d && echo
```

### View Fluent Bit Logs

```bash
kubectl logs -n logging -l app.kubernetes.io/name=fluent-bit --tail=50
```

### Test Log Collection

Deploy a test application:

```bash
kubectl create ns test-app
kubectl run nginx --image=nginx -n test-app
```

Check logs in Kibana:
1. Open Kibana URL in browser
2. Login with elastic credentials
3. Go to **Management** > **Stack Management** > **Index Management**
4. Verify `logstash-*` and `node-*` indices exist
5. Go to **Discover** to view logs

## Configuration

### Variables

| Variable | Description | Default |
|----------|-------------|---------|
| `aws_region` | AWS region | `ap-northeast-1` |
| `cluster_name` | EKS cluster name | `master-eks-cluster` |
| `aws_profile` | AWS CLI profile | `aws-profile` |
| `logging_namespace` | Kubernetes namespace | `logging` |
| `elasticsearch_replicas` | Elasticsearch replicas | `1` |
| `elasticsearch_storage_class` | Storage class | `gp2` |
| `kibana_service_type` | Kibana service type | `LoadBalancer` |
| `elastic_helm_chart_version` | Elasticsearch chart version | Latest |
| `kibana_helm_chart_version` | Kibana chart version | Latest |
| `fluentbit_helm_chart_version` | Fluent Bit chart version | Latest |

### Customize Fluent Bit

Edit `helm-values/fluentbit-values.yaml`:

- **Change log paths**: Modify `config.inputs`
- **Add filters**: Add to `config.filters`
- **Modify outputs**: Edit `config.outputs`
- **Adjust resources**: Set `resources.limits/requests`
- **Change index naming**: Edit `luaScripts.setIndex.lua`

Example: Increase memory limit for Fluent Bit:

```yaml
resources:
  limits:
    cpu: 200m
    memory: 256Mi
  requests:
    cpu: 100m
    memory: 128Mi
```

## Troubleshooting

### Elasticsearch Pod Not Starting

```bash
# Check pod status
kubectl describe pod -n logging elasticsearch-master-0

# Check PVC status
kubectl get pvc -n logging

# Check storage class
kubectl get storageclass
```

**Solution**: Ensure EBS CSI driver is installed and PVC is bound.

### Kibana LoadBalancer Pending

```bash
# Check service
kubectl describe svc -n logging kibana-kibana
```

**Solution**: Wait 3-5 minutes for AWS to provision the LoadBalancer.

### Fluent Bit Not Collecting Logs

```bash
# Check Fluent Bit logs
kubectl logs -n logging -l app.kubernetes.io/name=fluent-bit

# Check Elasticsearch connectivity
kubectl exec -n logging <fluent-bit-pod> -- \
  curl -k https://elasticsearch-master:9200
```

**Common Issues**:
- Elasticsearch not ready → Wait for ES cluster to be healthy
- Authentication failure → Check password in Fluent Bit config
- TLS errors → Verify `tls.verify Off` in Fluent Bit output

### No Logs in Kibana

1. **Create Index Pattern**:
   - Go to **Management** > **Stack Management** > **Index Patterns**
   - Click **Create index pattern**
   - Enter `logstash-*`
   - Select `@timestamp` as time field
   - Click **Create**

2. **Check Indices**:
   ```bash
   kubectl exec -n logging elasticsearch-master-0 -- \
     curl -k -u elastic:$(terraform output -raw elasticsearch_password) \
     https://localhost:9200/_cat/indices?v
   ```

3. **Generate Test Logs**:
   ```bash
   kubectl run test --image=busybox -n default -- sh -c "while true; do echo 'Test log'; sleep 5; done"
   ```

### Connection Refused to Elasticsearch

**Check Elasticsearch Service**:
```bash
kubectl get svc -n logging elasticsearch-master
```

Expected:
```
NAME                   TYPE        CLUSTER-IP      EXTERNAL-IP   PORT(S)    AGE
elasticsearch-master   ClusterIP   172.20.x.x      <none>        9200/TCP   5m
```

### Destroy Issues

If `terraform destroy` fails due to dependencies:

```bash
# Delete Kubernetes resources manually
kubectl delete namespace logging --force --grace-period=0

# Delete LoadBalancer manually
kubectl delete svc -n logging kibana-kibana

# Wait 2 minutes, then retry
terraform destroy
```

## Cleanup

### Using Script

```bash
chmod +x destroy.sh
./destroy.sh
```

### Manual Cleanup

```bash
terraform destroy
```

This will remove:
- Fluent Bit DaemonSet
- Kibana deployment and LoadBalancer
- Elasticsearch StatefulSet and PVCs
- Logging namespace
- EBS CSI driver addon

**Note**: The EKS cluster itself is NOT destroyed (it's a data source, not managed by this Terraform).

## Cost Considerations

### Resources Created

- **EBS Volumes**: gp2 storage for Elasticsearch (default: 30GB per replica)
- **Classic/Network Load Balancer**: For Kibana access
- **EKS Node Group**: Not created (assumes existing cluster)

### Estimated Monthly Cost (ap-northeast-1)

| Resource | Quantity | Cost |
|----------|----------|------|
| EBS gp2 (30GB) | 1 | $3.60 |
| Classic LB | 1 | $20.44 |
| **Total** | | **~$24/month** |

*Excludes existing EKS cluster costs*

## Advanced Configuration

### Scale Elasticsearch

Increase replicas for high availability:

```hcl
# terraform.tfvars
elasticsearch_replicas = 3
```

Then:
```bash
terraform apply
```

### Change Storage Size

Edit `helm-values/fluentbit-values.yaml` or create custom values:

```yaml
# In elasticsearch.tf, add:
set {
  name  = "volumeClaimTemplate.resources.requests.storage"
  value = "100Gi"
}
```

### Use NodePort Instead of LoadBalancer

```hcl
# terraform.tfvars
kibana_service_type = "NodePort"
```

Then access via:
```bash
kubectl port-forward -n logging svc/kibana-kibana 5601:5601
```

### Add Custom Parsers

Edit `helm-values/fluentbit-values.yaml`:

```yaml
config:
  customParsers: |
    [PARSER]
        Name my_custom_parser
        Format regex
        Regex ^(?<time>[^ ]+) (?<log>.*)$
        Time_Key time
        Time_Format %Y-%m-%dT%H:%M:%S.%L
```

### Enable Bookinfo Demo (Optional)

```hcl
# terraform.tfvars
enable_bookinfo_demo = true
```

Creates a separate `bookinfo` namespace with Istio demo application for testing log collection.

## File Structure

```
eks-elk-terraform/
├── main.tf                 # Provider configurations, EBS CSI driver
├── versions.tf             # Terraform and provider versions
├── variables.tf            # Input variables
├── terraform.tfvars        # Variable values
├── elasticsearch.tf        # Elasticsearch deployment
├── kibana.tf              # Kibana deployment
├── fluentbit.tf           # Fluent Bit deployment
├── outputs.tf             # Output values
├── apply.sh               # Deployment script
├── destroy.sh             # Cleanup script
├── README.md              # This file
└── helm-values/
    ├── fluentbit-values.yaml           # Fluent Bit Helm values template
    └── fluentbit-values-generated.yaml # Generated (gitignore)
```

## Security Best Practices

✅ **TLS Encryption**: Elasticsearch uses HTTPS  
✅ **Authentication**: Elastic built-in security enabled  
✅ **RBAC**: Kubernetes RBAC for service accounts  
✅ **IRSA**: IAM Roles for Service Accounts for EBS CSI  
✅ **Network Policies**: (Optional) Add network policies to restrict traffic  
✅ **Secrets Management**: Passwords stored in Kubernetes secrets  
✅ **Sensitive Outputs**: Marked as sensitive in Terraform  

### Recommended: Add Network Policies

```yaml
# network-policy.yaml
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: elasticsearch-netpol
  namespace: logging
spec:
  podSelector:
    matchLabels:
      app: elasticsearch-master
  policyTypes:
  - Ingress
  ingress:
  - from:
    - podSelector:
        matchLabels:
          app.kubernetes.io/name: fluent-bit
    - podSelector:
        matchLabels:
          app: kibana
    ports:
    - protocol: TCP
      port: 9200
```

Apply:
```bash
kubectl apply -f network-policy.yaml
```

## Monitoring

### Prometheus Integration (Optional)

Enable ServiceMonitor for Fluent Bit:

```yaml
# In helm-values/fluentbit-values.yaml
serviceMonitor:
  enabled: true
  namespace: monitoring
  interval: 10s
```

### Health Checks

Elasticsearch health endpoint:
```bash
curl -k -u elastic:PASSWORD https://<kibana-lb>:9200/_cluster/health
```

Fluent Bit metrics endpoint:
```bash
kubectl port-forward -n logging <fluent-bit-pod> 2020:2020
curl http://localhost:2020/api/v1/metrics/prometheus
```

## References

- [Elastic Helm Charts](https://github.com/elastic/helm-charts)
- [Fluent Bit Documentation](https://docs.fluentbit.io/)
- [EKS Best Practices - Logging](https://aws.github.io/aws-eks-best-practices/observability/logging/)
- [Elasticsearch on Kubernetes](https://www.elastic.co/guide/en/cloud-on-k8s/current/index.html)

## Support

For issues or questions:
1. Check [Troubleshooting](#troubleshooting) section
2. Review Terraform and Kubernetes logs
3. Consult official documentation

## License

This configuration is provided as-is for educational and operational purposes.

---

**Created**: 2025  
**Author**: Infrastructure Team  
**Cluster**: master-eks-cluster (ap-northeast-1)

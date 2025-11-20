# Terraform Configuration Updated - EKS Cluster Creation

## Problem Identified

The original configuration assumed an existing EKS cluster (`master-eks-cluster`), but the cluster doesn't exist in your AWS account.

```bash
Error: reading EKS Cluster (master-eks-cluster): couldn't find resource
```

## Solution Implemented

Updated Terraform configuration to **CREATE** the complete EKS cluster infrastructure instead of just referencing it.

## What Will Be Created

### 1. **VPC Infrastructure**
- VPC with CIDR `192.168.0.0/16`
- 3 Public subnets (for LoadBalancers)
- 3 Private subnets (for EKS nodes)
- NAT Gateway for internet access
- Internet Gateway
- Route tables

### 2. **EKS Cluster**
- Kubernetes version: 1.31
- IRSA (IAM Roles for Service Accounts) enabled
- Public endpoint enabled
- OIDC provider configured

### 3. **EKS Node Group**
- Instance type: t3.medium
- Desired: 2 nodes
- Min: 2 nodes
- Max: 4 nodes
- Capacity type: ON_DEMAND

### 4. **EBS CSI Driver**
- IAM role with proper permissions
- EKS addon installed
- Ready for persistent volumes

### 5. **Logging Stack** (as before)
- Elasticsearch (1 replica, gp2 storage)
- Kibana (LoadBalancer)
- Fluent Bit (DaemonSet)

## New Variables Added

```hcl
create_eks_cluster  = true           # Set to false if cluster exists
cluster_version     = "1.31"         # Kubernetes version
vpc_cidr            = "192.168.0.0/16"
node_instance_type  = "t3.medium"
node_desired_size   = 2
node_min_size       = 2
node_max_size       = 4
```

## Files Modified

1. **main.tf** - Added conditional logic for cluster creation
2. **eks-cluster.tf** - New file with VPC and EKS cluster resources
3. **variables.tf** - Added EKS cluster variables
4. **terraform.tfvars** - Added default values
5. **elasticsearch.tf** - Updated dependencies
6. **outputs.tf** - Added cluster outputs

## Deployment Time

**Estimated**: 15-20 minutes
- VPC: ~2 minutes
- EKS Cluster: ~10 minutes
- Node Group: ~5 minutes
- Logging Stack: ~3 minutes

## Cost Estimate (ap-northeast-1)

| Resource | Quantity | Monthly Cost (USD) |
|----------|----------|-------------------|
| EKS Cluster | 1 | $72.00 |
| EC2 t3.medium | 2 | ~$60.00 |
| NAT Gateway | 1 | ~$32.40 |
| EBS gp2 (30GB) | 1 | $3.60 |
| Classic LB | 1 | $20.44 |
| **Total** | | **~$188/month** |

## How to Deploy

### Option 1: Automated Script

```bash
cd /home/michale/eks-elk-terraform
./apply.sh
```

### Option 2: Manual Steps

```bash
cd /home/michale/eks-elk-terraform

# 1. Plan the deployment
terraform plan -out=tfplan

# 2. Apply the configuration
terraform apply tfplan

# 3. Configure kubectl
aws eks update-kubeconfig \
  --region ap-northeast-1 \
  --name master-eks-cluster \
  --profile master-programmatic-admin

# 4. Verify cluster
kubectl get nodes
kubectl get pods -n logging

# 5. Get Kibana URL and password
terraform output kibana_url
terraform output -raw elasticsearch_password
```

## Post-Deployment

### Access Kibana

```bash
# Get LoadBalancer URL
terraform output kibana_url

# Get password
terraform output -raw elasticsearch_password

# Login credentials
Username: elastic
Password: (from output above)
```

### Verify Installation

```bash
# Check all pods running
kubectl get pods -n logging

# Check Elasticsearch health
kubectl exec -n logging elasticsearch-master-0 -- \
  curl -k -u elastic:$(terraform output -raw elasticsearch_password) \
  https://localhost:9200/_cluster/health?pretty

# Generate test logs
kubectl run test --image=nginx -n default
```

## Using Existing Cluster (Future)

If you already have a cluster and want to use it:

1. Edit `terraform.tfvars`:
```hcl
create_eks_cluster = false
```

2. Ensure kubectl is configured:
```bash
aws eks update-kubeconfig --region ap-northeast-1 --name master-eks-cluster
```

3. Deploy:
```bash
terraform apply
```

## Cleanup

### Destroy Everything

```bash
./destroy.sh
```

Or manually:

```bash
terraform destroy
```

**Warning**: This will destroy:
- All logging data
- EKS cluster
- All nodes
- VPC and networking
- Total: ~90 resources

## Validation

Configuration validated successfully:

```bash
✅ terraform init      - Modules downloaded
✅ terraform validate  - Configuration valid
✅ terraform plan      - Ready to deploy
```

## Next Steps

1. Review the plan output
2. Run `./apply.sh` or `terraform apply`
3. Wait 15-20 minutes for deployment
4. Configure kubectl
5. Access Kibana and start monitoring logs

## Support

See `README.md` for:
- Detailed architecture
- Troubleshooting guide
- Customization options
- Security best practices

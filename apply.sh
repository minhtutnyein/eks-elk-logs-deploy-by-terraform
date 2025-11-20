#!/bin/bash
set -e

echo "==========================================="
echo "ELK Stack Deployment for EKS"
echo "==========================================="

# Check if AWS CLI is configured
if ! aws sts get-caller-identity --profile master-programmatic-admin &>/dev/null; then
    echo "ERROR: AWS profile 'master-programmatic-admin' is not configured"
    exit 1
fi

echo ""
echo "AWS Account: $(aws sts get-caller-identity --profile master-programmatic-admin --query Account --output text)"
echo "Region: ap-northeast-1"

# Check if we're creating a new cluster
CREATE_CLUSTER=$(grep -E "^create_eks_cluster" terraform.tfvars | awk '{print $3}')
if [ "$CREATE_CLUSTER" = "true" ]; then
    echo "Mode: Creating new EKS cluster (this will take ~15-20 minutes)"
else
    echo "Mode: Using existing EKS cluster"
    # Only check kubectl if using existing cluster
    if ! kubectl cluster-info &>/dev/null; then
        echo "ERROR: kubectl is not configured or cannot connect to existing cluster"
        echo "Run: aws eks update-kubeconfig --region ap-northeast-1 --name master-eks-cluster --profile master-programmatic-admin"
        exit 1
    fi
fi

echo ""
echo "Step 1: Initialize Terraform"
terraform init

echo ""
echo "Step 2: Validate Terraform configuration"
terraform validate

echo ""
echo "Step 3: Plan Terraform deployment"
terraform plan -out=tfplan

echo ""
echo "Step 4: Apply Terraform configuration"
read -p "Do you want to apply the plan? (yes/no): " confirm
if [ "$confirm" != "yes" ]; then
    echo "Deployment cancelled."
    exit 0
fi

terraform apply tfplan

echo ""
echo "==========================================="
echo "Deployment Complete!"
echo "==========================================="

echo ""
echo "Configuring kubectl..."
aws eks update-kubeconfig --region ap-northeast-1 --name master-eks-cluster --profile master-programmatic-admin

echo ""
echo "Retrieving deployment information..."
terraform output

echo ""
echo "Elasticsearch Password:"
terraform output -raw elasticsearch_password
echo ""

echo ""
echo "Kibana URL:"
terraform output -raw kibana_url
echo ""

echo ""
echo "Useful Commands:"
echo "----------------"
terraform output -raw deployment_commands

echo ""
echo "==========================================="
echo "Waiting for LoadBalancer to be ready..."
echo "This may take a few minutes..."
echo "==========================================="

kubectl wait --for=condition=ready pod -l app=kibana -n logging --timeout=300s || true

echo ""
echo "Access Kibana at: $(terraform output -raw kibana_url)"
echo "Username: elastic"
echo "Password: $(terraform output -raw elasticsearch_password)"

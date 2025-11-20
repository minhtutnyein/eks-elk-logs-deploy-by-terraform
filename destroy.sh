#!/bin/bash
set -e

echo "==========================================="
echo "ELK Stack Cleanup"
echo "==========================================="

echo "WARNING: This will destroy all ELK stack resources including:"
echo "  - Elasticsearch cluster and data"
echo "  - Kibana"
echo "  - Fluent Bit"
echo "  - All logs and indices"
echo ""

read -p "Are you sure you want to continue? (yes/no): " confirm
if [ "$confirm" != "yes" ]; then
    echo "Cleanup cancelled."
    exit 0
fi

echo ""
echo "Step 1: Planning destruction"
terraform plan -destroy -out=destroy.tfplan

echo ""
read -p "Proceed with destruction? (yes/no): " confirm2
if [ "$confirm2" != "yes" ]; then
    echo "Cleanup cancelled."
    exit 0
fi

echo ""
echo "Step 2: Destroying resources"
terraform apply destroy.tfplan

echo ""
echo "==========================================="
echo "Cleanup Complete!"
echo "==========================================="

# Clean up generated files
rm -f tfplan destroy.tfplan
rm -f helm-values/fluentbit-values-generated.yaml

echo "All ELK stack resources have been destroyed."

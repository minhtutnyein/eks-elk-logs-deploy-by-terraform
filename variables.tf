variable "aws_region" {
  description = "AWS region for deployment"
  type        = string
  default     = "ap-northeast-1"
}

variable "cluster_name" {
  description = "Name of the EKS cluster"
  type        = string
  default     = "master-eks-cluster"
}

variable "aws_profile" {
  description = "AWS CLI profile to use"
  type        = string
  default     = "master-programmatic-admin"
}

variable "logging_namespace" {
  description = "Kubernetes namespace for logging components"
  type        = string
  default     = "logging"
}

variable "elasticsearch_replicas" {
  description = "Number of Elasticsearch replicas"
  type        = number
  default     = 1
}

variable "elasticsearch_storage_class" {
  description = "Storage class for Elasticsearch"
  type        = string
  default     = "gp2"
}

variable "kibana_service_type" {
  description = "Kubernetes service type for Kibana"
  type        = string
  default     = "LoadBalancer"
}

variable "elastic_helm_chart_version" {
  description = "Version of Elasticsearch Helm chart"
  type        = string
  default     = "" # Latest by default
}

variable "kibana_helm_chart_version" {
  description = "Version of Kibana Helm chart"
  type        = string
  default     = "" # Latest by default
}

variable "fluentbit_helm_chart_version" {
  description = "Version of Fluent Bit Helm chart"
  type        = string
  default     = "" # Latest by default
}

variable "elasticsearch_password" {
  description = "Password for Elasticsearch elastic user (retrieved from Kubernetes secret)"
  type        = string
  sensitive   = true
  default     = ""
}

variable "enable_bookinfo_demo" {
  description = "Enable deployment of Istio Bookinfo demo application"
  type        = bool
  default     = false
}

variable "create_eks_cluster" {
  description = "Whether to create a new EKS cluster or use existing one"
  type        = bool
  default     = true
}

variable "vpc_cidr" {
  description = "CIDR block for VPC"
  type        = string
  default     = "192.168.0.0/16"
}

variable "cluster_version" {
  description = "Kubernetes version for EKS cluster"
  type        = string
  default     = "1.31"
}

variable "node_instance_type" {
  description = "EC2 instance type for EKS nodes"
  type        = string
  default     = "t3.medium"
}

variable "node_desired_size" {
  description = "Desired number of worker nodes"
  type        = number
  default     = 2
}

variable "node_min_size" {
  description = "Minimum number of worker nodes"
  type        = number
  default     = 2
}

variable "node_max_size" {
  description = "Maximum number of worker nodes"
  type        = number
  default     = 4
}

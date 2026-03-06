variable "cluster_name" {
  description = "Name of the EKS cluster"
  type        = string
  default     = "karpenter-essentials"
}

variable "region" {
  description = "AWS region where the cluster is deployed"
  type        = string
  default     = "us-east-1"
}

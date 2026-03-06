module "eks_poc" {
  source = "git::https://github.com/rafaelhueb92/terraform-module-eks-poc.git?ref=master"
  cluster_name       = var.cluster_name
  node_instance_type = "t3.medium"
  node_desired_size  = 2
  tags = {
    "karpenter.sh/discovery" = var.cluster_name
  }
  private_subnet_tags = {
     "karpenter.sh/discovery" = var.cluster_name
  }
}
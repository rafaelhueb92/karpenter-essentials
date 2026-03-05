module "eks_poc" {
  source = "git::https://github.com/rafaelhueb92/terraform-module-eks-poc.git?ref=master"
  cluster_name       = var.cluster_name
  tags = {
    "karpenter.sh/discovery" = var.cluster_name
  }
}
locals {
  oidc_issuer                 = module.eks_poc.eks_oidc
  eks_cluster_name            = module.eks_poc.cluster_name
  eks_cluster_node_group_name = "${module.eks_poc.cluster_name}-nodes"
  karpenter_node_role_name    = aws_iam_role.karpenter_node.name
  karpenter_version           = "1.5.0"
  karpenter_controller_role   = aws_iam_role.karpenter_controller
}
output context {
    value = module.eks_poc.configure_kubectl
}

output karpenter_node_role {
    value = local.karpenter_node_role_name
}
resource "aws_ec2_tag" "karpenter_security_group" {
  resource_id = module.eks_poc.cluster_sg
  key         = "karpenter.sh/discovery"
  value       = local.eks_cluster_name
}

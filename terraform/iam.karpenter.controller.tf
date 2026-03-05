
resource "aws_iam_role" "karpenter_controller" {
  name               = "KarpenterControllerRole-${module.eks_poc.cluster_name}"
  assume_role_policy = data.aws_iam_policy_document.karpenter_controller_trust.json
}

resource "aws_iam_role_policy" "karpenter_controller" {
  name   = "KarpenterControllerPolicy"
  role   = aws_iam_role.karpenter_controller.name
  policy = data.aws_iam_policy_document.karpenter_controller.json
}
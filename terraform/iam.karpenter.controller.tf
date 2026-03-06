
resource "aws_iam_role" "karpenter_controller" {
  name               = "KarpenterControllerRole-${module.eks_poc.cluster_name}"
  assume_role_policy = data.aws_iam_policy_document.karpenter_controller_trust.json
}

resource "aws_iam_policy" "karpenter_controller" {
  name   = "KarpenterControllerPolicy-${var.cluster_name}"
  policy = data.aws_iam_policy_document.karpenter_controller.json
}

resource "aws_iam_role_policy_attachment" "karpenter_controller" {
  policy_arn = aws_iam_policy.karpenter_controller.arn # "arn:aws:iam::aws:policy/AmazonEC2FullAccess"
  role       = aws_iam_role.karpenter_controller.name
}


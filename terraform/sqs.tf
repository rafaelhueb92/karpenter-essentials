# SQS queue for Spot interruption / rebalance event handling
resource "aws_sqs_queue" "karpenter_interruption" {
  name                      = "karpenter-interruption-${module.eks_poc.cluster_name}"
  message_retention_seconds = 300
  sqs_managed_sse_enabled   = true
}
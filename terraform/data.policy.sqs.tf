data "aws_iam_policy_document" "karpenter_interruption_queue_policy" {
  statement {
    sid     = "AllowEventBridgeToSendMessages"
    effect  = "Allow"
    actions = ["sqs:SendMessage"]
    resources = [aws_sqs_queue.karpenter_interruption.arn]

    principals {
      type        = "Service"
      identifiers = ["events.amazonaws.com"]
    }
  }
}
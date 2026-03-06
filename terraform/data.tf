data "aws_caller_identity" "current" {}
data "aws_region" "current" {}

data "tls_certificate" "eks_oidc" {
  url = module.eks_poc.eks_oidc_url
}

data "aws_ecrpublic_authorization_token" "token" {
  provider = aws.virginia
}
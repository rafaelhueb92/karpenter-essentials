resource "aws_iam_openid_connect_provider" "eks" {
  url             = module.eks_poc.eks_oidc_url
  client_id_list  = ["sts.amazonaws.com"]
  thumbprint_list = [data.tls_certificate.eks_oidc.certificates[0].sha1_fingerprint]
}

provider "helm" {
  kubernetes {
    host                   = module.eks_poc.cluster_endpoint
    cluster_ca_certificate = base64decode(module.eks_poc.cluster_ca_certificate)
    exec {
      api_version = "client.authentication.k8s.io/v1beta1"
      args        = ["eks", "get-token", "--cluster-name", module.eks_poc.cluster_name]
      command     = "aws"
    }
  }
}
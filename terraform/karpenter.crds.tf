resource "terraform_data" "karpenter_crds" {
  # Terraform only destroys+recreates this resource (and re-runs the provisioner)
  # when the Karpenter version changes. On every other apply it is a no-op.
  triggers_replace = {
    version = local.karpenter_version
  }

  provisioner "local-exec" {
    command = "chmod +x ${path.module}/cli/karpenter-crds-create.sh && ${path.module}/cli/karpenter-crds-create.sh"
    when    = create
    environment = {
      REGION             = var.region
      CLUSTER_NAME       = local.eks_cluster_name
      KARPENTER_VERSION  = local.karpenter_version
    }
  }
}

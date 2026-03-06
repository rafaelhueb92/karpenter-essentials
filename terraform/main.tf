terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
    helm = {
      source  = "hashicorp/helm"
      version = "~> 2.17"
    }
  }
}

# ECR Public is a global service whose API lives exclusively in us-east-1.
# A separate provider alias is required so aws_ecrpublic_authorization_token
# works regardless of which region the rest of the stack is deployed to.
provider "aws" {
  alias  = "virginia"
  region = "us-east-1"
}
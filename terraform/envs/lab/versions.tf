# Pin Terraform and provider versions so the video and your laptop match.
terraform {
  required_version = ">= 1.9.0" # 1.9+ lets variable checks look at other variables

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.74"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.9"
    }
    helm = {
      source  = "hashicorp/helm"
      version = "~> 3.3"
    }
  }

  # State stays on your machine (git-ignored). One person, one lab, torn down after.
  backend "local" {}
}

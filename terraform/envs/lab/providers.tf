provider "aws" {
  region = var.region

  # Every resource gets these labels, so cost-guard and teardown can find it.
  default_tags {
    tags = {
      Project  = "petclinic-lab"
      Owner    = var.owner
      Teardown = "after-recording"
    }
  }
}

# Helm talks to the EKS cluster (only used once enable_argocd = true).
provider "helm" {
  kubernetes = {
    host                   = try(module.eks[0].endpoint, "")
    cluster_ca_certificate = try(base64decode(module.eks[0].certificate_authority), "")
    exec = {
      api_version = "client.authentication.k8s.io/v1beta1"
      command     = "aws"
      args        = ["eks", "get-token", "--cluster-name", local.cluster_name, "--region", var.region]
    }
  }
}

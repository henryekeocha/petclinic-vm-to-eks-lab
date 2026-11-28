locals {
  name         = var.name
  cluster_name = "${var.name}-eks"
  ssm_prefix   = "/${var.name}"

  # Fixed IPs for the legacy VMs, inside private subnet A (10.20.10.0/24).
  # observability/prometheus-values.yaml scrapes these same IPs.
  private_a = cidrsubnet(var.vpc_cidr, 8, 10)
  legacy_ips = {
    web          = cidrhost(local.private_a, 10) # 10.20.10.10
    app_platform = cidrhost(local.private_a, 11) # 10.20.10.11
    app_services = cidrhost(local.private_a, 12) # 10.20.10.12
    db           = cidrhost(local.private_a, 13) # 10.20.10.13
  }

  # Where the services find MySQL: the old VM, or RDS after phase 6.
  db_host = var.db_target == "rds" ? module.rds[0].address : local.legacy_ips.db

  repo_root    = "${path.root}/../../.."
  ecr_registry = "${data.aws_caller_identity.current.account_id}.dkr.ecr.${var.region}.amazonaws.com"
}

data "aws_caller_identity" "current" {}

# Read the persistent stack's outputs (artifacts bucket) from its local state.
data "terraform_remote_state" "bootstrap" {
  backend = "local"
  config = {
    path = "${path.root}/../../bootstrap/terraform.tfstate"
  }
}

# ------------------------------------------------------------------
# "terraform test" with FAKE (mock) providers: checks every phase
# plans cleanly without an AWS account, without spending a cent.
#   cd terraform/envs/lab && terraform init -backend=false && terraform test
# ------------------------------------------------------------------

mock_provider "aws" {
  mock_data "aws_availability_zones" {
    defaults = { names = ["us-east-1a", "us-east-1b"] }
  }
  mock_data "aws_caller_identity" {
    defaults = { account_id = "123456789012" }
  }
  mock_data "aws_ssm_parameter" {
    defaults = { value = "ami-0123456789abcdef0" }
  }
  # Real-looking ARNs, because the provider checks ARN format.
  mock_resource "aws_lb" {
    defaults = { arn = "arn:aws:elasticloadbalancing:us-east-1:123456789012:loadbalancer/app/petclinic-alb/1234567890abcdef" }
  }
  mock_resource "aws_lb_target_group" {
    defaults = { arn = "arn:aws:elasticloadbalancing:us-east-1:123456789012:targetgroup/petclinic/1234567890abcdef" }
  }
  mock_resource "aws_iam_role" {
    defaults = { arn = "arn:aws:iam::123456789012:role/petclinic-mock" }
  }
  mock_resource "aws_iam_policy" {
    defaults = { arn = "arn:aws:iam::123456789012:policy/petclinic-mock" }
  }
  mock_resource "aws_launch_template" {
    defaults = { id = "lt-0123456789abcdef0" }
  }
  mock_resource "aws_ssm_parameter" {
    defaults = { arn = "arn:aws:ssm:us-east-1:123456789012:parameter/petclinic/db/username" }
  }
}
mock_provider "random" {}
mock_provider "helm" {}

override_data {
  target = data.terraform_remote_state.bootstrap
  values = { outputs = { artifacts_bucket = "petclinic-lab-artifacts-123456789012" } }
}

variables {
  admin_cidrs   = ["203.0.113.10/32"]
  enable_legacy = false
  enable_alb    = false
  enable_eks    = false
  enable_argocd = false
  enable_rds    = false
  db_target     = "vm"
  k8s_weight    = 0
}

run "phase_0_nothing_on" {
  command = plan
  assert {
    condition     = length(module.legacy) == 0 && length(module.eks) == 0
    error_message = "By default no VMs and no cluster should be planned."
  }
}

run "phase_1_legacy_and_alb" {
  command = plan
  variables {
    enable_legacy = true
    enable_alb    = true
  }
  assert {
    condition     = length(module.legacy) == 1 && length(module.alb) == 1
    error_message = "Phase 1 should plan the legacy VMs and the ALB."
  }
  assert {
    condition     = local.db_host == "10.20.10.13"
    error_message = "Before phase 6 the services must use the DB VM."
  }
}

run "phase_4_eks_only" {
  command = plan
  variables {
    enable_eks = true
  }
  assert {
    condition     = length(module.eks) == 1 && length(module.legacy) == 0
    error_message = "Session B: EKS without legacy VMs."
  }
}

run "phase_6_everything_on_rds" {
  command = apply # apply against mocks = nothing real is created
  variables {
    enable_legacy = true
    enable_alb    = true
    enable_eks    = true
    enable_argocd = true
    enable_rds    = true
    db_target     = "rds"
  }
  # The EKS internals were already checked in phase_4; here we fake its outputs.
  override_module {
    target = module.eks
    outputs = {
      cluster_name              = "petclinic-eks"
      endpoint                  = "https://example.eks.amazonaws.com"
      certificate_authority     = "bW9jaw=="
      cluster_security_group_id = "sg-0123456789abcdef0"
      node_group_ready          = "petclinic-eks:default"
    }
  }
  assert {
    condition     = local.db_host == module.rds[0].address
    error_message = "db_target = rds must point every service at RDS."
  }
}

run "phase_7_weight_50" {
  command = plan
  variables {
    enable_legacy = true
    enable_alb    = true
    k8s_weight    = 50
  }
  assert {
    condition     = output.k8s_weight == 50
    error_message = "The dial should read 50."
  }
}

run "weight_out_of_range_is_rejected" {
  command = plan
  variables {
    enable_legacy = true
    enable_alb    = true
    k8s_weight    = 150
  }
  expect_failures = [var.k8s_weight]
}

run "rds_target_needs_rds" {
  command = plan
  variables {
    db_target = "rds"
  }
  expect_failures = [var.db_target]
}

# ==================================================================
# The lab, phase by phase. Each "enable_*" flag switches on a phase.
# scripts/apply-phase.sh flips the flags in phase.auto.tfvars.json.
#   Phase 1  enable_legacy + enable_alb   (old world + the dial)
#   Phase 4  enable_eks                   (the new world)
#   Phase 5  enable_argocd                (GitOps takes over)
#   Phase 6  enable_rds, then db_target = "rds"
#   Phase 7  k8s_weight 0 -> 10 -> 50 -> 100, legacy_power = "stopped"
# ==================================================================

module "network" {
  source       = "../../modules/network"
  name         = local.name
  region       = var.region
  cidr         = var.vpc_cidr
  cluster_name = local.cluster_name
}

module "secrets" {
  source  = "../../modules/ssm-secrets"
  prefix  = local.ssm_prefix
  db_host = local.db_host
}

# ---------------- Phase 1: the legacy estate ----------------
module "legacy" {
  source = "../../modules/legacy-vms"
  count  = var.enable_legacy ? 1 : 0

  name                     = local.name
  region                   = var.region
  vpc_id                   = module.network.vpc_id
  vpc_cidr                 = module.network.vpc_cidr
  subnet_id                = module.network.private_subnet_ids[0]
  ips                      = local.legacy_ips
  artifacts_bucket         = data.terraform_remote_state.bootstrap.outputs.artifacts_bucket
  ssm_prefix               = local.ssm_prefix
  ssm_parameter_arn_prefix = module.secrets.parameter_arn_prefix
  bootstrap_dir            = "${local.repo_root}/legacy/bootstrap"
  allow_from_alb           = var.enable_alb
  alb_security_group_id    = var.enable_alb ? module.alb[0].security_group_id : null
  power_state              = var.legacy_power
}

module "alb" {
  source = "../../modules/alb-cutover"
  count  = var.enable_alb ? 1 : 0

  name              = local.name
  vpc_id            = module.network.vpc_id
  vpc_cidr          = module.network.vpc_cidr
  public_subnet_ids = module.network.public_subnet_ids
  allowed_cidrs     = var.alb_allowed_cidrs
  attach_legacy     = var.enable_legacy
  web_instance_id   = var.enable_legacy ? module.legacy[0].web_instance_id : null
  k8s_weight        = var.k8s_weight # <- THE cutover dial
}

# ---------------- Phase 4: EKS ----------------
module "eks" {
  source = "../../modules/eks"
  count  = var.enable_eks ? 1 : 0

  cluster_name         = local.cluster_name
  kubernetes_version   = var.kubernetes_version
  subnet_ids           = module.network.private_subnet_ids
  public_access_cidrs  = var.admin_cidrs
  admin_principal_arns = var.admin_principal_arns
  node_instance_types  = var.node_instance_types
  node_capacity_type   = var.node_capacity_type
  node_desired         = var.node_desired
}

module "pod_identity" {
  source = "../../modules/eks-pod-identity"
  count  = var.enable_eks ? 1 : 0

  cluster_name             = module.eks[0].cluster_name
  ssm_parameter_arn_prefix = module.secrets.parameter_arn_prefix
}

# Let the ALB send traffic straight to pod IPs on port 8080.
resource "aws_vpc_security_group_ingress_rule" "alb_to_pods" {
  count                        = var.enable_eks && var.enable_alb ? 1 : 0
  security_group_id            = module.eks[0].cluster_security_group_id
  referenced_security_group_id = module.alb[0].security_group_id
  from_port                    = 8080
  to_port                      = 8080
  ip_protocol                  = "tcp"
  description                  = "ALB to api-gateway pods"
}

# ---------------- Phase 5: Argo CD ----------------
module "argocd" {
  source = "../../modules/argocd-bootstrap"
  count  = var.enable_argocd ? 1 : 0

  argocd_values_file = "${local.repo_root}/argocd/bootstrap/values.yaml"
  repo_url           = var.repo_url
  target_revision    = var.target_revision

  # Facts from Terraform that the Kubernetes side needs.
  app_values = {
    repoURL        = var.repo_url
    targetRevision = var.target_revision
    region         = var.region
    clusterName    = local.cluster_name
    vpcId          = module.network.vpc_id
    imageRegistry  = "${local.ecr_registry}/${var.name}"
    imageTag       = var.image_tag
    targetGroupArn = var.enable_alb ? module.alb[0].k8s_target_group_arn : ""
    ssmPrefix      = local.ssm_prefix
    database       = { enabled = var.db_target == "rds" } # phase 6 flips this
    genai          = { enabled = var.genai_enabled }
  }

  depends_on = [module.eks, module.pod_identity]
}

# ---------------- Phase 6: RDS ----------------
module "rds" {
  source = "../../modules/rds"
  count  = var.enable_rds ? 1 : 0

  name       = local.name
  vpc_id     = module.network.vpc_id
  subnet_ids = module.network.private_subnet_ids
  username   = module.secrets.db_username
  password   = module.secrets.db_password

  # Map keys depend only on flags, so Terraform knows them at plan time.
  allowed_security_groups = merge(
    var.enable_eks ? { eks-pods = module.eks[0].cluster_security_group_id } : {},
    var.enable_legacy ? {
      legacy-app = module.legacy[0].app_security_group_id
      legacy-db  = module.legacy[0].db_security_group_id
    } : {}
  )
}

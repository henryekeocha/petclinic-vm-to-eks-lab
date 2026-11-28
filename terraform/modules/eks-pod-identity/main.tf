# ------------------------------------------------------------------
# eks-pod-identity: give two pods their own AWS badge, no keys.
#   1. AWS Load Balancer Controller -> registers pod IPs in the ALB
#   2. External Secrets Operator    -> reads the DB password from SSM
# ------------------------------------------------------------------

locals {
  # "Pods in this cluster may wear this badge." Same trust for both roles.
  pod_trust = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "pods.eks.amazonaws.com" }
      Action    = ["sts:AssumeRole", "sts:TagSession"]
    }]
  })
}

# --- 1. Load Balancer Controller --------------------------------------
resource "aws_iam_role" "lb_controller" {
  name               = "${var.cluster_name}-lb-controller"
  assume_role_policy = local.pod_trust
}

resource "aws_iam_policy" "lb_controller" {
  name   = "${var.cluster_name}-lb-controller"
  policy = file("${path.module}/policies/lb-controller.json") # official policy from the controller's repo (v3.7.0)
}

resource "aws_iam_role_policy_attachment" "lb_controller" {
  role       = aws_iam_role.lb_controller.name
  policy_arn = aws_iam_policy.lb_controller.arn
}

# Glue: "the service account kube-system/aws-load-balancer-controller wears this role".
resource "aws_eks_pod_identity_association" "lb_controller" {
  cluster_name    = var.cluster_name
  namespace       = "kube-system"
  service_account = "aws-load-balancer-controller"
  role_arn        = aws_iam_role.lb_controller.arn
}

# --- 2. External Secrets -----------------------------------------------
resource "aws_iam_role" "external_secrets" {
  name               = "${var.cluster_name}-external-secrets"
  assume_role_policy = local.pod_trust
}

resource "aws_iam_policy" "external_secrets" {
  name = "${var.cluster_name}-external-secrets"
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect   = "Allow"
      Action   = ["ssm:GetParameter", "ssm:GetParameters", "ssm:GetParametersByPath"]
      Resource = "${var.ssm_parameter_arn_prefix}/*" # ONLY /petclinic/* parameters
    }]
  })
}

resource "aws_iam_role_policy_attachment" "external_secrets" {
  role       = aws_iam_role.external_secrets.name
  policy_arn = aws_iam_policy.external_secrets.arn
}

resource "aws_eks_pod_identity_association" "external_secrets" {
  cluster_name    = var.cluster_name
  namespace       = "external-secrets"
  service_account = "external-secrets"
  role_arn        = aws_iam_role.external_secrets.arn
}

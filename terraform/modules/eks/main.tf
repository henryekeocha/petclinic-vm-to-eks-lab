# ------------------------------------------------------------------
# eks: the Kubernetes control plane. AWS runs the "brain";
# we only pay $0.10 an hour for it.
# ------------------------------------------------------------------

resource "aws_eks_cluster" "this" {
  name     = var.cluster_name
  version  = var.kubernetes_version # pin a version in STANDARD support ($0.10/h, not $0.60/h)
  role_arn = aws_iam_role.cluster.arn

  # We install the network add-ons ourselves (addons.tf), so we can see them.
  bootstrap_self_managed_addons = false

  vpc_config {
    subnet_ids              = var.subnet_ids          # private subnets only
    endpoint_private_access = true                    # nodes talk to the brain inside the VPC
    endpoint_public_access  = true                    # kubectl from your laptop...
    public_access_cidrs     = var.public_access_cidrs # ...but only from YOUR IP
  }

  # "API" = who-can-log-in is managed with access entries (access.tf), not a ConfigMap.
  access_config {
    authentication_mode                         = "API"
    bootstrap_cluster_creator_admin_permissions = true # whoever runs apply becomes admin
  }

  enabled_cluster_log_types = [] # control-plane logs cost money; off for the lab

  # STANDARD = never slide into paid extended support ($0.60/h) when the version ages.
  upgrade_policy {
    support_type = "STANDARD"
  }

  depends_on = [aws_iam_role_policy_attachment.cluster]
}

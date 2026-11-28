# Add-ons: small system programs every cluster needs.

locals {
  addons_before_nodes = ["vpc-cni", "kube-proxy", "eks-pod-identity-agent"]
}

# Pod networking (vpc-cni), service routing (kube-proxy),
# and the agent that hands IAM roles to pods (pod identity).
resource "aws_eks_addon" "core" {
  for_each                    = toset(local.addons_before_nodes)
  cluster_name                = aws_eks_cluster.this.name
  addon_name                  = each.value
  resolve_conflicts_on_create = "OVERWRITE"
}

# DNS inside the cluster. It runs as pods, so it needs nodes first.
resource "aws_eks_addon" "coredns" {
  cluster_name                = aws_eks_cluster.this.name
  addon_name                  = "coredns"
  resolve_conflicts_on_create = "OVERWRITE"
  depends_on                  = [aws_eks_node_group.default]
}

# The worker nodes: the EC2 machines where our pods actually run.
# A launch template sets the disk size, safer metadata settings and the lab tags.
resource "aws_launch_template" "node" {
  name_prefix            = "${var.cluster_name}-node-"
  vpc_security_group_ids = [aws_eks_cluster.this.vpc_config[0].cluster_security_group_id] # the group EKS adds anyway
  block_device_mappings {
    device_name = "/dev/xvda"
    ebs {
      volume_type = "gp3"
      volume_size = var.node_disk_gb # room for ~10 Java images
      encrypted   = true
    }
  }

  metadata_options {
    http_tokens                 = "required"
    http_put_response_hop_limit = 2 # lets pods reach instance metadata through the node
  }

  dynamic "tag_specifications" { # default_tags don't reach nodes or their disks
    for_each = ["instance", "volume"]
    content {
      resource_type = tag_specifications.value
      tags          = merge(data.aws_default_tags.current.tags, { Name = "${var.cluster_name}-node" })
    }
  }
}

resource "aws_eks_node_group" "default" {
  cluster_name    = aws_eks_cluster.this.name
  node_group_name = "default"
  node_role_arn   = aws_iam_role.node.arn
  subnet_ids      = var.subnet_ids # private subnets: nodes get no public IPs

  instance_types = var.node_instance_types # 2 x t3.large = 16 GB RAM in total
  capacity_type  = var.node_capacity_type  # ON_DEMAND to record, SPOT for cheap dry runs
  ami_type       = "AL2023_x86_64_STANDARD"

  scaling_config {
    min_size     = var.node_min
    desired_size = var.node_desired # change this number, run plan, watch the diff
    max_size     = var.node_max
  }

  launch_template {
    id      = aws_launch_template.node.id
    version = aws_launch_template.node.latest_version
  }

  update_config {
    max_unavailable = 1
  }

  depends_on = [aws_iam_role_policy_attachment.node]
}

# The Project/Owner/Teardown tags from the provider block.
data "aws_default_tags" "current" {}

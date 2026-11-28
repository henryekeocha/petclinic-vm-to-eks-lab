output "cluster_name" {
  value = aws_eks_cluster.this.name
}

output "endpoint" {
  value = aws_eks_cluster.this.endpoint
}

output "certificate_authority" {
  value = aws_eks_cluster.this.certificate_authority[0].data
}

output "cluster_security_group_id" {
  description = "EKS puts nodes (and so pods) in this security group."
  value       = aws_eks_cluster.this.vpc_config[0].cluster_security_group_id
}

output "node_group_ready" {
  description = "Use in depends_on for things that need running nodes."
  value       = aws_eks_node_group.default.id
}

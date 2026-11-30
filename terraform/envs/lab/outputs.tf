output "app_url" {
  description = "Open this in a browser."
  value       = var.enable_alb ? "http://${module.alb[0].dns_name}" : null
}

output "k8s_weight" {
  description = "Percent of traffic currently going to Kubernetes."
  value       = var.k8s_weight
}

output "cluster_name" {
  value = var.enable_eks ? module.eks[0].cluster_name : null
}

output "kubeconfig_command" {
  value = var.enable_eks ? "aws eks update-kubeconfig --region ${var.region} --name ${module.eks[0].cluster_name}" : null
}

output "legacy_instance_ids" {
  value = var.enable_legacy ? module.legacy[0].instance_ids : {}
}

output "legacy_ips" {
  value = local.legacy_ips
}

output "db_host" {
  value = local.db_host
}

output "rds_address" {
  value = var.enable_rds ? module.rds[0].address : null
}

output "k8s_target_group_arn" {
  value     = var.enable_alb ? module.alb[0].k8s_target_group_arn : null
  sensitive = true # ARNs carry the account number; keep them off the screen
}

output "legacy_target_group_arn" {
  value     = var.enable_alb ? module.alb[0].legacy_target_group_arn : null
  sensitive = true # ARNs carry the account number; keep them off the screen
}

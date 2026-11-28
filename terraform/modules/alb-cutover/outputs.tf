output "dns_name" {
  description = "Open http://<this> in a browser."
  value       = aws_lb.this.dns_name
}

output "security_group_id" {
  value = aws_security_group.alb.id
}

output "legacy_target_group_arn" {
  value = aws_lb_target_group.legacy.arn
}

output "k8s_target_group_arn" {
  value = aws_lb_target_group.k8s.arn
}

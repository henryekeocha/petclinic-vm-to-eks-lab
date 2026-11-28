output "artifacts_bucket" {
  value = aws_s3_bucket.artifacts.bucket
}

output "ecr_registry" {
  value = "${data.aws_caller_identity.current.account_id}.dkr.ecr.${var.region}.amazonaws.com"
}

output "ecr_repositories" {
  value = { for k, r in aws_ecr_repository.svc : k => r.repository_url }
}

output "github_actions_role_arn" {
  description = "Put this in the GitHub repo variable AWS_ROLE_ARN (not a secret, but keep it off screen)."
  value       = local.gha ? aws_iam_role.gha_ecr[0].arn : ""
}

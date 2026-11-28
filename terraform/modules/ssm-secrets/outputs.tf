output "db_username" {
  value = aws_ssm_parameter.db_username.value
}

output "db_password" {
  value     = random_password.db.result
  sensitive = true
}

output "parameter_arn_prefix" {
  description = "Use in IAM policies: arn:...:parameter/petclinic/*"
  value       = replace(aws_ssm_parameter.db_username.arn, "/db/username", "")
}

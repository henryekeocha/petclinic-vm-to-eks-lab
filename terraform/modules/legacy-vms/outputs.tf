output "instance_ids" {
  value = { for k, vm in aws_instance.vm : k => vm.id }
}

output "web_instance_id" {
  value = aws_instance.vm["web"].id
}

output "app_security_group_id" {
  value = aws_security_group.vm["app"].id
}

output "db_security_group_id" {
  value = aws_security_group.vm["db"].id
}

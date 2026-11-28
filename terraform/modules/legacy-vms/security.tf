# Firewalls (security groups) for the three kinds of VM.

resource "aws_security_group" "vm" {
  for_each    = toset(["web", "app", "db"])
  name        = "${var.name}-legacy-${each.key}"
  description = "Legacy ${each.key} VMs"
  vpc_id      = var.vpc_id
  tags        = { Name = "${var.name}-legacy-${each.key}" }
}

# All VMs may call out (package installs, S3, SSM).
resource "aws_vpc_security_group_egress_rule" "all" {
  for_each          = aws_security_group.vm
  security_group_id = each.value.id
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1"
}

# web VM: only the load balancer may knock, on port 80.
resource "aws_vpc_security_group_ingress_rule" "web_from_alb" {
  count                        = var.allow_from_alb ? 1 : 0
  security_group_id            = aws_security_group.vm["web"].id
  referenced_security_group_id = var.alb_security_group_id
  from_port                    = 80
  to_port                      = 80
  ip_protocol                  = "tcp"
}

# app VMs: anything inside the VPC may call any port.
# That is a typical "legacy smell" we write down in phase 2.
resource "aws_vpc_security_group_ingress_rule" "app_from_vpc" {
  security_group_id = aws_security_group.vm["app"].id
  cidr_ipv4         = var.vpc_cidr
  ip_protocol       = "tcp"
  from_port         = 1024
  to_port           = 65535
}

# db VM: MySQL port, only from app VMs.
resource "aws_vpc_security_group_ingress_rule" "db_from_app" {
  security_group_id            = aws_security_group.vm["db"].id
  referenced_security_group_id = aws_security_group.vm["app"].id
  from_port                    = 3306
  to_port                      = 3306
  ip_protocol                  = "tcp"
}

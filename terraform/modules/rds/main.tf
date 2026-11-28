# ------------------------------------------------------------------
# rds: a managed MySQL. AWS patches it and backs it up (if we ask).
# Small and single-zone: right for a lab, wrong for production.
# ------------------------------------------------------------------

resource "aws_db_subnet_group" "this" {
  name       = "${var.name}-db"
  subnet_ids = var.subnet_ids # private subnets only
}

resource "aws_security_group" "db" {
  name        = "${var.name}-rds"
  description = "Who may connect to MySQL on RDS"
  vpc_id      = var.vpc_id
  tags        = { Name = "${var.name}-rds" }
}

# Open port 3306 to each allowed group: EKS pods, legacy app VMs,
# and the legacy DB VM (it pushes the data across in phase 6).
resource "aws_vpc_security_group_ingress_rule" "mysql" {
  for_each                     = var.allowed_security_groups
  security_group_id            = aws_security_group.db.id
  referenced_security_group_id = each.value
  from_port                    = 3306
  to_port                      = 3306
  ip_protocol                  = "tcp"
  description                  = "from ${each.key}"
}

resource "aws_db_instance" "this" {
  identifier     = "${var.name}-mysql"
  engine         = "mysql"
  engine_version = var.engine_version # same major version as the old VM
  instance_class = var.instance_class # db.t4g.micro: about $0.016 an hour

  allocated_storage = 20
  storage_type      = "gp3"
  storage_encrypted = true

  db_name  = "petclinic"
  username = var.username
  password = var.password # comes from the ssm-secrets module, never typed

  db_subnet_group_name   = aws_db_subnet_group.this.name
  vpc_security_group_ids = [aws_security_group.db.id]
  publicly_accessible    = false # no internet address at all
  multi_az               = false # one zone: cheap, not highly available

  backup_retention_period = 0     # lab: no backups
  skip_final_snapshot     = true  # lab: delete means gone
  deletion_protection     = false # lab: let terraform destroy it
  apply_immediately       = true
}

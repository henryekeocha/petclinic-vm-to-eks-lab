# ------------------------------------------------------------------
# ssm-secrets: the database password and friends, stored in
# SSM Parameter Store (standard tier = free). VMs and Kubernetes
# both read from HERE, so there is one source of truth.
# ------------------------------------------------------------------

# Terraform invents a strong password. Nobody types it, nobody commits it.
# (It is kept in the local state file, which .gitignore keeps out of Git.)
resource "random_password" "db" {
  length  = 24
  special = false # letters + digits only: safe inside a JDBC URL
}

resource "aws_ssm_parameter" "db_username" {
  name  = "${var.prefix}/db/username"
  type  = "String"
  value = var.db_username
}

# SecureString = encrypted at rest with the AWS-managed key. Still free.
resource "aws_ssm_parameter" "db_password" {
  name  = "${var.prefix}/db/password"
  type  = "SecureString"
  value = random_password.db.result
}

# Where the database lives. Phase 1-5: the DB VM. Phase 6: RDS.
# Changing this ONE value repoints every service, old and new.
resource "aws_ssm_parameter" "db_host" {
  name  = "${var.prefix}/db/host"
  type  = "String"
  value = var.db_host
}

# Optional key for genai-service. "demo" means "no real key".
resource "aws_ssm_parameter" "openai_api_key" {
  name  = "${var.prefix}/genai/openai_api_key"
  type  = "SecureString"
  value = "demo"

  lifecycle {
    ignore_changes = [value] # set the real key by hand; Terraform won't undo it
  }
}

# Grafana's admin password: made once, kept in SSM, copied into Kubernetes by
# External Secrets (k8s/templates/externalsecret-grafana.yaml). It stays the same
# across Argo CD syncs, so Grafana doesn't restart or log you out on every push.
resource "random_password" "grafana" {
  length  = 20
  special = false
}

resource "aws_ssm_parameter" "grafana_admin_password" {
  name  = "${var.prefix}/grafana/admin-password"
  type  = "SecureString"
  value = random_password.grafana.result
}

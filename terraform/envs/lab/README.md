# terraform/envs/lab: the root module

`terraform.tfvars` (copy from `terraform.tfvars.example`): `admin_cidrs`, `repo_url`, optional `alb_allowed_cidrs`, `node_capacity_type`.
`phase.auto.tfvars.json` (written by scripts): `enable_legacy`, `enable_alb`, `enable_eks`, `enable_argocd`, `enable_rds`, `db_target`, `k8s_weight`, `legacy_power`.

Reads the artifacts bucket name from `../../bootstrap/terraform.tfstate`, so apply `terraform/bootstrap` first.
Note: `network` and `ssm-secrets` are always on in this root (any lab apply creates the VPC + NAT).

`terraform test` runs `tests/phases.tftest.hcl` against mock providers (no AWS, no cost).

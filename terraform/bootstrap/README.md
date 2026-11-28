# terraform/bootstrap: persistent, tiny, cheap

Budgets (monthly $40 with 60%/85% actual + 100% forecast alerts; daily $10), 8 ECR repos (`petclinic/<service>`, scan on push, keep last 3, `force_delete`), private artifacts bucket (`force_destroy`).
`terraform.tfvars`: set `alert_email` (placeholder `CHANGE-ME@example.com` by default). Apply with `scripts/apply-phase.sh 0`; destroyed only by `scripts/teardown.sh --all`.

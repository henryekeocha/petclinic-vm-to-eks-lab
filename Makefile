# Shortcuts. Everything here except "validate" and "test" talks to AWS.
.PHONY: validate test preflight teardown cost

validate:   ## offline: fmt, validate, helm lint, kubeconform, shellcheck
	scripts/validate-offline.sh

test:       ## offline: terraform test with mock providers (all phases)
	cd terraform/envs/lab && terraform init -backend=false -input=false >/dev/null && terraform test

preflight:
	scripts/preflight.sh

cost:
	scripts/cost-guard.sh

teardown:
	scripts/teardown.sh

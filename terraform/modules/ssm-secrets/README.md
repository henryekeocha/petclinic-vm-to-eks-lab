# module: ssm-secrets

**Status:** built. **Phase(s):** 1,6,8

Generated DB password, Grafana admin password + optional genai API key stored as SSM Parameter Store SecureStrings (free standard tier); read by VMs (instance role) and by External Secrets (Pod Identity).

**Files:** main.tf, variables.tf, outputs.tf

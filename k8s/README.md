# k8s/: platform objects (small Helm chart `petclinic-platform`)

Deployed by Argo app `platform` (sync wave -2) into namespace `petclinic`:
- `SecretStore aws-ssm`: SSM Parameter Store in the lab region (auth = EKS Pod Identity of the External Secrets controller).
- `ExternalSecret petclinic-db`: `/petclinic/db/{host,username,password}` -> Secret `petclinic-db`.
- `ExternalSecret petclinic-genai` (only if `genai.enabled`).

The gateway's `TargetGroupBinding` lives in the generic service chart (`helm/petclinic-service/templates/targetgroupbinding.yaml`).
NetworkPolicies are out of scope for the lab (the VPC CNI network-policy agent is off); listed as a follow-up in `docs/assessment/risk-register.md`.

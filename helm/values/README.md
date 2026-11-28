# helm/values: one small file per service

Argo CD renders `helm/petclinic-service` once per file here (`argocd/apps/templates/services.yaml`), adding:
`image.registry`, `image.tag`, `database.enabled`, `targetGroupBinding.targetGroupArn` (from Terraform via the root app).

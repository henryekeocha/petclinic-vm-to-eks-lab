# Phase 5: Helm + Argo CD app of apps

**Goal:** every service arrives in one GitOps sync.

**Needs:** the repo pushed somewhere the cluster can read (`repo_url` in `terraform.tfvars`). Images in ECR.
```bash
scripts/apply-phase.sh 5                       # session C: legacy + EKS + Argo CD
kubectl -n argocd get applications -w          # watch the waves go green
scripts/verify/phase-5.sh
kubectl -n argocd port-forward svc/argocd-server 8081:80
```
**Files to show:** `terraform/modules/argocd-bootstrap/main.tf`, `argocd/bootstrap/values.yaml` (health check for waves), `argocd/apps/values.yaml` (services + waves), `argocd/apps/templates/services.yaml` (the loop), `helm/petclinic-service/templates/{deployment,service}.yaml`, `helm/values/api-gateway.yaml`.

**Checkpoint:** all apps Synced/Healthy; 8 pods in `petclinic` (gateway x2); `/actuator/info` says `k8s`. Data is still in-memory (fixed in phase 6).

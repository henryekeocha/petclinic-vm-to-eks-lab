# argocd/: GitOps with an app of apps (phase 5)

- `bootstrap/values.yaml`: Argo CD Helm values (installed by Terraform). Includes the `Application` health check so sync waves wait for each child app.
- `bootstrap/root-app.yaml`: the root Application as a readable manifest (Terraform creates the real one through the `argocd-apps` chart).
- `apps/`: Helm chart that renders the children:

| Wave | Apps |
|---|---|
| -3 | aws-load-balancer-controller, external-secrets |
| -2 | platform (`k8s/`: SecretStore, ExternalSecrets) |
| -1 | config-server, tracing-server (Zipkin) |
| 0 | discovery-server |
| 1 | api-gateway, customers-service, vets-service, visits-service, admin-server (+ genai-service if enabled) |
| 2 | prometheus, grafana, grafana-dashboards |

**Important:** Argo CD reads from Git, so `repo_url` must point at a repo the cluster can reach (the public repo or your public fork, or add repo credentials to Argo CD). Nothing in this lab pushes anywhere for you.

UI: `kubectl -n argocd port-forward svc/argocd-server 8081:80`, user `admin`, password: `kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath='{.data.password}' | base64 -d`.

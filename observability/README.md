# observability/ (phase 8)

- `prometheus-values.yaml`: Prometheus server only (no Alertmanager, node exporter, kube-state-metrics), 2 days retention, no disk. Scrapes:
  - `petclinic-k8s`: pods in `petclinic` with the `prometheus.io/scrape` annotation, labelled `platform=k8s`
  - `petclinic-legacy`: the legacy VMs at their fixed IPs (10.20.10.11/12), labelled `platform=legacy-vm`
- `grafana-values.yaml`: Grafana with the Prometheus datasource and the dashboard sidecar.
- `dashboards/`: `migration.json` (traffic by platform, % on K8s, 5xx, latency, up, heap) and `petclinic-metrics.json` (upstream dashboard). Kustomize turns them into ConfigMaps.

The legacy VMs' security group allows the VPC on ports 1024-65535, so in-cluster Prometheus can scrape them.
Access: `kubectl -n observability port-forward svc/grafana 3000:80`, user `admin`.
The password is made by Terraform (`random_password`), kept in SSM as a SecureString (`/petclinic/grafana/admin-password`), and copied by External Secrets into Secret `grafana-admin` (`k8s/templates/externalsecret-grafana.yaml`). Grafana reads it with `admin.existingSecret`, so it stays the same on every Argo CD sync.
Copy it without showing it: `aws ssm get-parameter --name /petclinic/grafana/admin-password --with-decryption --query Parameter.Value --output text | pbcopy` (Linux: `| xclip -selection clipboard`).

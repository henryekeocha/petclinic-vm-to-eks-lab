# observability/ (phase 8)

- `prometheus-values.yaml`: Prometheus server only (no Alertmanager, node exporter, kube-state-metrics), 2 days retention, no disk. Scrapes:
  - `petclinic-k8s`: pods in `petclinic` with the `prometheus.io/scrape` annotation, labelled `platform=k8s`
  - `petclinic-legacy`: the legacy VMs at their fixed IPs (10.20.10.11/12), labelled `platform=legacy-vm`
- `grafana-values.yaml`: Grafana with the Prometheus datasource and the dashboard sidecar.
- `dashboards/`: `migration.json` (traffic by platform, % on K8s, 5xx, latency, up, heap) and `petclinic-metrics.json` (upstream dashboard). Kustomize turns them into ConfigMaps.

The legacy VMs' security group allows the VPC on ports 1024-65535, so in-cluster Prometheus can scrape them.
Access: `kubectl -n observability port-forward svc/grafana 3000:80` (see grafana-values.yaml for the password command).

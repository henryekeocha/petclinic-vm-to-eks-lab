# Phase 8: Observability and the manager slide

**Goal:** prove the new platform is healthy; explain the project to managers.
```bash
kubectl -n observability port-forward svc/grafana 3000:80     # dashboard: PetClinic - Migration
scripts/verify/phase-8.sh
scripts/cost-guard.sh report
scripts/teardown.sh            # end of session (add --all at the very end)
```
**Files to show:** `observability/prometheus-values.yaml` (two scrape jobs, `platform` label), `observability/dashboards/migration.json` (the "share on Kubernetes" query), `observability/grafana-values.yaml`, `slides/manager-slide.md`.

**Checkpoint:** Prometheus `up` by platform; Migration dashboard shows the lines crossing during the cutover window; cost report printed; after teardown, the tag check returns nothing.

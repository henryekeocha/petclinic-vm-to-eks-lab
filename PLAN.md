# PLAN: VMware-style VMs -> Kubernetes (EKS) with Terraform: Spring PetClinic Microservices

Status: **repo built and validated offline** (no AWS resources exist). See section 7 "As built" for what changed from the first draft.
Companion docs: `COST_ESTIMATE.md`, `RESOURCES.md`, `OPEN_DECISIONS.md`.

## 0. What we are migrating (checked against upstream on 2026-11-28)

Upstream `main` @ `81152fa` (Spring Boot 4.1.2, Spring Cloud 2025.1.4, **Java 17**; latest GitHub release tag is v4.0.1, so we pin the commit, not the tag).

| Service | Port | Role | In lab |
|---|---|---|---|
| config-server | 8888 | Spring Cloud Config. Default backend is a **public GitHub repo at runtime** | Yes. We switch to `native` backend with a pinned copy (`legacy/config-repo`) |
| discovery-server | 8761 | Eureka | Yes (kept as-is: "migrate, don't redesign") |
| api-gateway | 8080 | Spring Cloud Gateway + the AngularJS UI. Routes `/api/{customer,vet,visit,genai}/**` via `lb://` (Eureka) | Yes. The thing the ALB points at |
| customers-service | 8081 | owners + pets (JPA) | Yes |
| visits-service | 8082 | visits (JPA) | Yes |
| vets-service | 8083 | vets (JPA) | Yes |
| admin-server | 9090 | Spring Boot Admin (discovers via Eureka) | Yes (nice demo, small) |
| genai-service | 8084 | Spring AI chatbot; needs `OPENAI_API_KEY` (defaults to `demo`) | Built + chart ready, **deployed disabled by default** (no key, saves RAM). Used for the secrets demo only if Henry supplies a key |
| tracing-server | 9411 | Zipkin (`openzipkin/zipkin`, not a PetClinic jar) | K8s only (1 tiny pod). Legacy estate runs without it (services just log failed span export): an honest "legacy gap" |
| MySQL | 3306 | Activated by Spring profile `mysql` on customers/visits/vets. Default config in the config repo is `localhost:3306 root/petclinic`, **overridable by env vars** | Legacy: MySQL 8.4 on a DB VM. Target: RDS MySQL (phase 6) |
| Prometheus / Grafana | 9090 / 3000 | Upstream compose ships both + dashboards in `docker/grafana` | Phase 8 on K8s |

Key facts that shape the plan:
- Upstream Docker image is profile `docker` (`SPRING_PROFILES_ACTIVE=docker`): it hardcodes the hostnames `config-server`, `discovery-server`, `tracing-server`. On K8s, Services with those exact names make **the same images/jars work with zero code change**. On VMs we reproduce it with `/etc/hosts` (a deliberate "legacy smell" for phase 2).
- Without the `mysql` profile every service uses in-memory HSQLDB. So **before phase 6 the K8s copy has its own throwaway data**: perfect for "app boots", useless for cutover. This is why phase 6 (state) precedes phase 7 (traffic).
- Prometheus metrics are at `/actuator/prometheus` on every service (upstream scrapes only gateway/customers/visits/vets).

## 1. Target architecture (one picture in words)

```
Internet -> ALB (HTTP:80, listener rule = weighted forward, Terraform-owned weights)
              |-- TG legacy-vm  (weight 100-k)  -> nginx VM -> api-gateway VM -> (Eureka) -> services on 2 app VMs -> MySQL
              '-- TG k8s-pods   (weight k)      -> api-gateway PODS (via TargetGroupBinding, ip targets) -> services on EKS -> RDS
Both estates share ONE database (RDS) from phase 6 on, so shifting traffic in either direction never loses writes.
```
- Region us-east-1, 2 AZs, 1 NAT gateway, VMs and nodes in private subnets, VMs reachable only via SSM Session Manager (no SSH keys, no public IPs).
- Cutover "dial" is a single Terraform variable: `k8s_weight` (0..100) on the ALB listener. Rollback = set it to 0 (about 30 s). No DNS TTLs, no domain needed.
- All services move at once (one Argo sync = every service; one weight change = all traffic), per the brief.
- Nothing in K8s creates AWS load balancers or volumes (no Ingress, no PVCs; Prometheus/Grafana use emptyDir) so teardown can never orphan billable resources.

## 2. Repo layout (final; skeleton already created)

```
petclinic-vm-to-eks-lab/
  README.md  PLAN.md  COST_ESTIMATE.md  RESOURCES.md  OPEN_DECISIONS.md  NOTICE.md
  .gitignore  .editorconfig  .env.example  versions.env  Makefile(later)
  app/            pin/fetch upstream source (src/ is git-ignored)
  legacy/         what runs on the VMs: systemd/ nginx/ mysql/ config-repo/ bootstrap/
  docker/         Dockerfile, compose.yaml (local smoke test)
  terraform/      bootstrap/ (budgets, ECR, S3)   envs/lab/   modules/{network,legacy-vms,alb-cutover,eks,eks-pod-identity,argocd-bootstrap,rds,ssm-secrets}
  helm/           petclinic-service/ (ONE generic chart)  values/<svc>.yaml
  argocd/         bootstrap/ (values, root-app)   apps/ (app-of-apps children, sync waves)
  k8s/            namespaces, ExternalSecrets, TargetGroupBinding, NetworkPolicies
  observability/  prometheus + grafana values, dashboards
  scripts/        preflight, fetch-source, build-and-push, upload-artifacts, apply-phase, seed-db, migrate-db,
                  shift-traffic, rollback, cost-guard, teardown, cost-model.py, verify/phase-N.sh
  docs/           architecture, assessment/, runbooks/, pricing-snapshots/
  slides/        manager-slide
```
Conventions: every AWS resource gets default tags `Project=petclinic-lab`, `Owner=henry`, `Phase=N`, `Teardown=after-recording`. Terraform state is local and git-ignored (single operator, no DynamoDB/S3 backend cost). `.terraform.lock.hcl` is committed.

## 3. Phase-by-phase plan

Recording times are **raw on-camera minutes**; expect about 60% of that after editing (about 75-80 min finished, or 3 episodes). "Env" = what is running in AWS while recording that phase (maps to cost sessions A-D).

### Phase 1: Tour of the legacy VM estate  (~10 min, Env: session A)
- **Goal:** viewers see a believable "VMware-style" estate before we touch it.
- **Built:** `apply-phase.sh 1` creates VPC/NAT, 4 VMs (web/nginx; app-platform: config+discovery+gateway+admin; app-services: customers+vets+visits; db: MySQL 8.4), SSM role, public ALB at 100% legacy. Jars are built once (`build-and-push.sh --jars`) and uploaded to S3 by `upload-artifacts.sh`; VMs pull them in cloud-init.
- **Files:** `terraform/modules/{network,legacy-vms,alb-cutover,ssm-secrets}`, `terraform/envs/lab/main.tf`, `legacy/systemd/*.service`, `legacy/nginx/nginx.conf`, `legacy/bootstrap/vm.sh.tftpl`, `legacy/bin/*.sh`, `legacy/mysql/*`, `scripts/{upload-artifacts,apply-phase}.sh`.
- **Checkpoint (`scripts/verify/phase-1.sh`):** `curl http://$ALB/` returns the PetClinic UI (HTTP 200); `curl $ALB/api/customer/owners` returns JSON; `curl $ALB/actuator/info` shows `"platform":"legacy-vm"`; via SSM: `systemctl list-units 'petclinic-*'` shows 7 active units; Eureka (SSM port-forward 8761) lists the registered clients (api-gateway, customers, vets, visits, admin; exact list confirmed at build time).
- **Key-line callouts:** `petclinic-customers-service.service` (`EnvironmentFile`, `Restart=always`, `-Xmx256m`: "this is what a VM-era deploy unit looks like"); `nginx.conf` (`proxy_pass`, `add_header X-Served-By`); `vm.sh.tftpl` (the `/etc/hosts` block: "hard-coded neighbours"); `alb-cutover/main.tf` weighted `forward` block (foreshadow).

### Phase 2: Assessment of dependencies, config, state, risks  (~10 min, Env: session A)
- **Goal:** show how a real migration starts: inventory before containers.
- **Built:** `docs/assessment/*` produced by `scripts/assess.sh` (read-only SSM commands + `ss -tlnp`, `systemctl cat`, `mysql -e 'show tables'`) and finished by hand.
- **Files:** `docs/assessment/{dependency-map,config-inventory,state-inventory,risk-register}.md`.
- **Checkpoint:** the risk register table on screen with every row having owner and phase that mitigates it. Expected findings: (1) Config Server pulls from a public GitHub repo at runtime (-> native/pinned copy); (2) DB creds `root/petclinic` in config repo (-> SSM + External Secrets); (3) `/etc/hosts` coupling and Eureka registering IPs (-> K8s Services of same names); (4) MySQL on a single VM = only stateful part (-> RDS, phase 6); (5) `spring.sql.init.mode: ALWAYS` re-runs seed scripts on every boot (verify idempotent before multi-replica); (6) startup order dependency config -> discovery -> rest (-> sync waves + probes); (7) JVM sizing (-Xmx on VMs vs container memory limits); (8) no tracing on legacy; (9) logs only in journald (-> stdout + Grafana later); (10) sticky sessions: none (stateless UI), so weighted routing is safe.
- **Key-line callouts:** `config-inventory.md` DB block (`jdbc:mysql://localhost:3306 ... root / petclinic`), `application.yml` `eureka.instance.prefer-ip-address: true`, `spring.sql.init.mode: ALWAYS`.

### Phase 3: Containerize every service  (~12 min, Env: none needed; session B start)
- **Goal:** one clean image per service, built the same way.
- **Built:** `docker/Dockerfile` (multi-stage; layered jar extract; eclipse-temurin 17 JRE; non-root user; `JAVA_TOOL_OPTIONS=-XX:MaxRAMPercentage=70`), `docker/compose.yaml` for local smoke test, `scripts/build-and-push.sh` (mvn package -> docker build x8 -> push to ECR with git-sha tag). Images: config-server, discovery-server, api-gateway, customers-service, vets-service, visits-service, admin-server, genai-service.
- **Files:** `docker/*`, `scripts/{fetch-source,build-and-push}.sh`, `terraform/bootstrap/ecr.tf` (8 repos + lifecycle "keep last 3").
- **Checkpoint (`verify/phase-3.sh`):** `docker compose -f docker/compose.yaml up` then `http://localhost:8080` shows the UI; `aws ecr describe-images` lists 8 repos each with the sha tag; image-size table in `docker/README.md`.
- **Key-line callouts:** `Dockerfile` (`jarmode=tools extract --layers` "why the image rebuilds in seconds"; `USER 10001` "don't run as root"; `MaxRAMPercentage` "the JVM must know it's in a box"); `ecr.tf` `scan_on_push` and `lifecycle_policy` (cost control).

### Phase 4: Terraform the cluster  (~30 min; Env: session B)
- **Goal:** build EKS from scratch in readable Terraform; nobody clicks in the console.
- **Built:** `apply-phase.sh 4` => `enable_eks=true`: cluster, access entry for Henry's SSO role, managed node group (2x t3.large, private subnets, gp3 30 GB), add-ons (vpc-cni, coredns, kube-proxy, eks-pod-identity-agent), Pod Identity roles for LB controller + External Secrets. Show `terraform plan` (read the plan like a bill), `apply`, `state list`, then deliberately change node count and show the diff, then `fmt`/`validate`/`tflint`.
- **Files:** `terraform/modules/eks/*`, `terraform/modules/eks-pod-identity/*`, `terraform/envs/lab/{main,variables,outputs,providers,versions}.tf`.
- **Checkpoint (`verify/phase-4.sh`):** `aws eks update-kubeconfig` then `kubectl get nodes` => 2 Ready; `kubectl get pods -A` => coredns, kube-proxy, aws-node, eks-pod-identity-agent Running; `terraform state list | wc -l` equals the number printed in RESOURCES.md.
- **Key-line callouts:** `versions.tf` (`required_version`, provider pin: "reproducible"); `eks/main.tf` `aws_eks_cluster` (`version`, `endpoint_public_access_cidrs = [your IP]/32`, `enabled_cluster_log_types = []` "logs cost money"), `access_config { authentication_mode = "API" }`; `nodegroup.tf` (`instance_types`, `scaling_config`, `subnet_ids` = private); `eks-pod-identity/main.tf` (`aws_eks_pod_identity_association`: "pods get IAM roles without keys"); `envs/lab/variables.tf` feature flags; `network` NAT block ("this one line is the biggest fixed cost").

### Phase 5: Helm charts + Argo CD app-of-apps  (~18 min, Env: session C)
- **Goal:** every service lands on the cluster in one sync, from Git.
- **Built:** Terraform `argocd-bootstrap` installs Argo CD (Helm) + applies `argocd/bootstrap/root-app.yaml`. Root app renders `argocd/apps/*` (about 14 child Applications) with sync waves: -2 LB controller + External Secrets, -1 config-server, 0 discovery-server, 1 gateway + customers/vets/visits/admin (+ zipkin), 2 observability. One generic chart `helm/petclinic-service` + 9 values files. Services run on in-memory DB at this point (honest limitation, fixed in phase 6).
- **Files:** `helm/petclinic-service/templates/*`, `helm/values/*.yaml`, `argocd/**`, `k8s/` (platform chart), `terraform/modules/argocd-bootstrap/*`.
- **Checkpoint (`verify/phase-5.sh`):** `kubectl -n argocd get applications` => root + children all `Synced/Healthy`; `kubectl -n petclinic get pods` => 8 service pods (api-gateway x2) + zipkin Running; `kubectl -n petclinic port-forward svc/api-gateway 8080` then browser shows UI; `curl localhost:8080/actuator/info` => `"platform":"k8s"`; Eureka lists the same registered clients.
- **Key-line callouts:** `root-app.yaml` (`path: argocd/apps`, `automated: {prune, selfHeal}`); one child e.g. `customers-service.yaml` (`argocd.argoproj.io/sync-wave`, `valueFiles`); `helm/petclinic-service/templates/deployment.yaml` (`readinessProbe` on `/actuator/health`, `resources.requests/limits`, `env INFO_PLATFORM=k8s`); `helm/values/api-gateway.yaml`.

### Phase 6: Database, secrets, config  (~15 min, Env: session C)
- **Goal:** move the only stateful thing first, and make both estates share it so cutover is reversible.
- **Built:** `apply-phase.sh 6` => RDS MySQL 8.4 db.t4g.micro (created off-camera before recording: ~8 min). `scripts/migrate-db.sh`: brief write freeze, `mysqldump` from DB VM (via SSM) -> restore to RDS, row-count compare, then repoint legacy `EnvironmentFile`s to RDS and restart (VMs now use RDS too). K8s: External Secrets Operator reads SSM SecureString `/petclinic/db/password` => K8s Secret; services get `SPRING_PROFILES_ACTIVE=docker,mysql` + `SPRING_DATASOURCE_URL/USERNAME/PASSWORD` env (override of the `localhost:3306` defaults: relies on upstream `allow-override`/`override-none`; verify in test). Config Server already runs `native` with the pinned config baked into its image.
- **Files:** `terraform/modules/{rds,ssm-secrets}/*`, `scripts/migrate-db.sh`, `legacy/mysql/dump-to.sh`, `legacy/bin/fetch-db-env.sh`, `k8s/templates/*`, `helm/petclinic-service/templates/deployment.yaml`.
- **Checkpoint (`verify/phase-6.sh`):** `kubectl -n petclinic get externalsecret` => `SecretSynced`; row counts (owners, pets, vets, visits) identical before/after; add a pet in the **legacy** UI via ALB, see it in the **K8s** UI via port-forward (proof of one shared DB); `grep -r petclinic helm k8s` shows no password in Git.
- **Key-line callouts:** `rds/main.tf` (`publicly_accessible = false`, SG source = node SG + VM SG, `skip_final_snapshot` "lab only"); `ssm-secrets/main.tf` (`random_password` + `SecureString`); `externalsecret.yaml` (`secretStoreRef`, `remoteRef.key`); deployment env (`valueFrom.secretKeyRef`); `.gitignore` lines for tfstate/tfvars ("state contains the password").

### Phase 7: Cutover all services together, gradual shift, live rollback  (~20 min, Env: session D)
- **Goal:** the payoff. Move 100% of traffic VM -> K8s in steps, then prove rollback.
- **Built:** `helm/petclinic-service/templates/targetgroupbinding.yaml` (enabled for api-gateway only; registers gateway pod IPs into the Terraform-created `k8s-pods` target group); `scripts/shift-traffic.sh N` (= `terraform apply -var k8s_weight=N` on the lab root, listener-only change); `scripts/verify/traffic-split.sh` (200 curls tallying `/actuator/info.platform`); `scripts/rollback.sh` (= weight 0). Steps: 0 -> 10 -> 50 -> 100 with a bake check at each (error rate in the tally + Argo health). Live rollback demo: at 50%, break K8s on purpose (`scripts/demo-break.sh on`: a Git commit setting customers-service `replicas: 0`, because Argo CD selfHeal would undo a `kubectl scale` within seconds; gateway health check stays green but `/api/customer` errors), show errors in the tally loop, run `rollback.sh`, show errors vanish within about 30 s. Then restore, go 100%, stop legacy VMs (`legacy_power=stopped`; kept 24 h for fast rollback, destroyed later with `enable_legacy=false`).
- **Files:** `terraform/modules/alb-cutover/*`, `helm/petclinic-service/templates/targetgroupbinding.yaml`, `scripts/{shift-traffic,rollback,legacy-power}.sh`, `scripts/verify/traffic-split.sh`, `docs/runbooks/{cutover,rollback}.md`.
- **Checkpoint (`verify/phase-7.sh`):** tally at weight 10/50/100 approximates 10/50/100% `k8s` (within sampling noise); after rollback tally = 100% `legacy-vm` with 0 non-2xx; at the end `aws elbv2 describe-target-health` shows legacy targets drained and k8s targets healthy.
- **Key-line callouts:** `alb-cutover/main.tf` `forward { target_group { arn = legacy  weight = 100 - var.k8s_weight } target_group { arn = k8s weight = var.k8s_weight } }` and `variable "k8s_weight"` validation (0..100); `targetgroupbinding.yaml` (`targetType: ip`, `targetGroupARN`); `shift-traffic.sh` (the one `terraform apply -var` line); `nginx.conf` header vs `INFO_PLATFORM` env (how we *see* which side answered).

### Phase 8: Observability (Grafana) and cost/risk summary slide  (~12 min, Env: session D)
- **Goal:** prove the new platform is healthy, then translate the project into manager language.
- **Built:** Argo apps for Prometheus and Grafana (upstream charts, in-cluster, emptyDir, port-forward access, no LB). Dashboards: upstream PetClinic dashboards from `docker/grafana/dashboards` + a "Migration" dashboard (request rate by `platform`, p95 latency, 5xx during the cutover window, JVM heap). `slides/manager-slide.md`: one slide, four boxes: **Approach** (everything at once, behind a dial), **Risk** (state shared, rollback 30 s, top-3 risks from phase 2), **Rollback** (one variable), **Cost** (actual spend from `cost-guard.sh report` vs the estimate; steady-state monthly run-rate of the target stack).
- **Files:** `observability/*`, `argocd/apps/{prometheus,grafana}.yaml`, `slides/manager-slide.md`, `scripts/cost-guard.sh`.
- **Checkpoint (`verify/phase-8.sh`):** Grafana (port-forward 3000) shows the Migration dashboard with traffic by platform crossing over (replay the cutover window); Prometheus targets page shows all services UP; `scripts/cost-guard.sh report` prints running spend and what is still up.
- **Key-line callouts:** `prometheus-values.yaml` (pod annotation scrape `prometheus.io/path: /actuator/prometheus`); dashboard JSON `expr` for requests by platform (label `platform` added via Micrometer common tag env `MANAGEMENT_METRICS_TAGS_PLATFORM`); slide cost box.

### Wrap: teardown (~5 min, closing)
`scripts/teardown.sh` => `terraform destroy` (lab) then `--all` also destroys `bootstrap` (budgets, ECR, S3). Checkpoint: `aws resourcegroupstaggingapi get-resources --tag-filters Key=Project,Values=petclinic-lab` returns empty; `scripts/cost-guard.sh` prints "nothing billable running".

## 4. Recording schedule (4 sessions, teardown between)

| Session | Phases | Env while recording | Typical hours up | Prep before camera |
|---|---|---|---|---|
| A | 1, 2 | Legacy VMs + ALB + NAT | 4 h | `apply-phase.sh 1` (about 6 min) |
| B | 3, 4 | ECR (persistent) then EKS + nodes + NAT | 5 h | EKS create about 12 min is **on camera**, narrated plan/apply |
| C | 5, 6 | Legacy + EKS + RDS + ALB | 6 h | rebuild legacy + EKS + RDS off-camera (~25 min), seed DB |
| D | 7, 8 | Same as C | 6 h | same prep; then teardown |
Plus 1 full dry run (8 h) before session A is strongly recommended. Hours/cost model: `COST_ESTIMATE.md`.

## 5. Guardrails (apply to the whole project)
- No `terraform apply` or any AWS call until Henry approves `COST_ESTIMATE.md` + `RESOURCES.md`. Credentials never touch the box: Henry runs apply on his machine with SSO; the box does only offline work (`terraform validate`/`fmt`, `helm lint`/`template`, `kubeconform`, shellcheck).
- Cost guard: AWS Budgets (monthly $25/$40, daily $10) + `scripts/cost-guard.sh` (read-only: lists tagged billable resources and uptime; `--watch` loop; warns after N hours).
- Repo name, owner and license are decided (henryekeocha/petclinic-vm-to-eks-lab, public, Apache-2.0). The `script/` folder (narration, shot list, approval packet) is git-ignored until Henry approves it.
- The `.gitignore` blocks tfstate, all `*.tfvars` (except `*.tfvars.example`), kubeconfigs, `.env`, keys, jars.

## 6. Build order for the next stage (same folder)
1. `scripts/` + `docker/` + `legacy/` + `app/` (works offline; jar build needs JDK 17 + Maven: not installed on the box yet; Docker not available, so image builds are validated on Henry's machine).
2. `terraform/` modules + `envs/lab`: validate only (`terraform init -backend=false && terraform validate`; needs `terraform` binary installed on the box).
3. `helm/`, `argocd/`, `k8s/`, `observability/`: `helm lint`, `helm template`, `kubeconform`.
4. `slides/`, `docs/`.

## 7. As built (2026-11-28): changes from the first draft
- **One user-data template** (`legacy/bootstrap/vm.sh.tftpl`, role passed in) + plain setup scripts in `legacy/bin/` shipped in `legacy-bundle.tgz` via S3, instead of four large templates (keeps user-data tiny and the scripts readable/lintable).
- **DB location is one SSM parameter** (`/petclinic/db/host`). VMs read it at every service start (`ExecStartPre=+fetch-db-env.sh`); Kubernetes reads it through External Secrets. Phase 6 flips `db_target`, which updates the parameter and sets `database.enabled` for the Kubernetes services.
- **Phase switches live in `terraform/envs/lab/phase.auto.tfvars.json`** (git-ignored), written by the scripts, so `shift-traffic.sh` and `apply-phase.sh` can never undo each other.
- **TargetGroupBinding is in the generic chart** (enabled for api-gateway) with the ARN passed Terraform -> root app -> child app. `k8s/` became a tiny Helm chart (SecretStore + ExternalSecrets).
- **Root app is created with the `argocd-apps` chart** (helm provider only, no kubernetes provider).
- **Config repo is baked into the config-server image** (Dockerfile target `config-server`) and copied to the VM; same files on both platforms.
- **Traffic tally uses the nginx header** `X-Served-By: legacy-vm` (no app dependency); `/actuator/info` `platform` is a bonus.
- **Prometheus scrapes the legacy VMs too** (fixed IPs, `platform=legacy-vm`), so the Migration dashboard shows both worlds crossing over.
- **`terraform test` with mock providers** (`terraform/envs/lab/tests/phases.tftest.hcl`): every phase planned/applied against fakes, $0, no AWS account. Good on-camera moment in phase 4.
- `seed-db.sh` dropped: the services create schema + sample data themselves (idempotent). Added `legacy-power.sh`, `validate-offline.sh`, `lib.sh`, `Makefile`.
- api-gateway runs **2 replicas** in Kubernetes (so a restart during cutover doesn't drop the k8s target group to zero).

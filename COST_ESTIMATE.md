# AWS cost estimate: PetClinic VM -> EKS lab

**Region recommendation: us-east-1 (N. Virginia).** Same or lowest on-demand prices for every service used, and the AWS Price List data below was pulled for it. Prices looked up **2026-11-28** from the AWS Price List bulk API (official source behind the pricing pages); full URLs and file versions in `docs/pricing-snapshots/SOURCES.md`. The model is reproducible: `python3 scripts/cost-model.py`.

> As built (2026-11-28): the code creates the same billable resources this estimate assumes (4 VMs, 1 NAT, 1 ALB, EKS + 2x t3.large, RDS db.t4g.micro). No cost change. Only additions are free (SSM standard parameters, IAM, security-group rules); api-gateway runs 2 pods, which fits the same nodes.

## Headline

| Scenario | Environment hours up | Total (no contingency) | Planning figure (+20%) |
|---|---|---|---|
| **Low** (no dry run, nothing goes wrong) | 16 h | **$7.61** | $9.13 |
| **Expected** (4 sessions + 1 full dry run + retakes) | 21 h sessions + 12 h extra = 33 h | **$17.91** | **$21.49** |
| **High** (long sessions, 2 dry runs, retakes, one environment left running ~14 h by mistake) | 32 h sessions + 38 h extra = 70 h | **$41.30** | $49.56 |

Target was about $20-40: the expected case lands at about $18-21; the high case is around the top of the range, and the cost guards below are designed to make anything above it hard to hit. **The only way to blow the budget is leaving the environment up** (about $12.40/day, about $87/week at the full-stack rate), which is why teardown is scripted and budget-alarmed.

## 1. Hourly run-rates (us-east-1, on-demand)

| Component | Rate | Source |
|---|---|---|
| EKS control plane (standard support) | $0.10/hr per cluster. **Extended-support versions cost $0.60/hr**, so we pin a standard-support K8s version (1.36) | https://aws.amazon.com/eks/pricing/ |
| EKS worker nodes: 2x t3.large ($0.0832/hr each) | $0.1664/hr | https://aws.amazon.com/ec2/pricing/on-demand/ |
| Legacy VMs: 2x t3.small ($0.0208) + 2x t3.medium ($0.0416) | $0.1248/hr | same |
| NAT gateway (1) | $0.045/hr + $0.045/GB processed | same (EC2 / NAT in Price List) |
| Public IPv4 (NAT EIP; 2 ALB addresses) | $0.005/hr each | https://aws.amazon.com/vpc/pricing/ |
| ALB | $0.0225/hr + $0.008/LCU-hr (about 1 LCU at demo traffic) | https://aws.amazon.com/elasticloadbalancing/pricing/ |
| EBS gp3: 90 GB legacy VMs + 60 GB nodes | $0.08/GB-month = about $0.0164/hr | https://aws.amazon.com/ebs/pricing/ |
| RDS MySQL db.t4g.micro Single-AZ + 20 GB gp3 | $0.016/hr + $0.115/GB-month (about $0.0192/hr) | https://aws.amazon.com/rds/mysql/pricing/ |

Environment modes (what is running when):

| Mode | Contents | $/hr | Itemization |
|---|---|---|---|
| **L** (sessions A) | NAT + ALB + 4 legacy VMs + their EBS | **$0.2252** | NAT 0.0500, ALB 0.0405, VMs+EBS 0.1347 |
| **E** (session B) | NAT + EKS + 2 nodes + their EBS | **$0.3230** | NAT 0.0500, EKS 0.1000, nodes 0.1664, EBS 0.0066 |
| **F** (sessions C, D, dry run) | everything incl. RDS | **$0.5173** | L + EKS/nodes 0.2730 + RDS 0.0192 |

## 2. Recording schedule assumed (teardown after every session)

| Session | Phases | Mode | Low h | Expected h | High h |
|---|---|---|---|---|---|
| A | 1-2 legacy tour + assessment | L | 3 | 4 | 6 |
| B | 3-4 containers + Terraform EKS | E | 4 | 5 | 8 |
| C | 5-6 Helm/Argo + DB/secrets | F | 4.5 | 6 | 9 |
| D | 7-8 cutover/rollback + observability | F | 4.5 | 6 | 9 |
| Extra (F) | dry run(s), retakes, forgotten time | F | 0 | 12 (1 dry run 8 h + 4 h retakes) | 38 (2 dry runs 16 h + 8 h retakes + 14 h forgotten) |

Each session includes setup/prep before the camera rolls (about 25 min rebuilding EKS + legacy + RDS in C/D) and wrap-up.

## 3. Itemized totals (from `scripts/cost-model.py`)

| Line | Low | Expected | High |
|---|---|---|---|
| Session A (L) | $0.68 | $0.90 | $1.35 |
| Session B (E) | $1.29 | $1.61 | $2.58 |
| Session C (F) | $2.33 | $3.10 | $4.66 |
| Session D (F) | $2.33 | $3.10 | $4.66 |
| Dry runs / retakes / forgotten (F) | $0.00 | $6.21 | $19.66 |
| NAT data processing (8 / 15 / 40 GB x $0.045): image pulls, Helm charts, SSM, jar downloads | $0.36 | $0.67 | $1.80 |
| ECR storage (2.5 / 3 / 4 GB x $0.10 x 0.5 / 1 / 1.5 months; lifecycle keeps last 3 images) | $0.12 | $0.30 | $0.60 |
| T3 "unlimited" CPU-credit surcharge allowance ($0.05/vCPU-hr only if credits run out; JVM startup bursts) | $0.00 | $1.00 | $4.00 |
| S3 artifacts, SSM params, data-out (first 100 GB/month free), misc | $0.50 | $1.00 | $2.00 |
| **Total** | **$7.61** | **$17.91** | **$41.30** |
| **+20% contingency** | $9.13 | $21.49 | $49.56 |

Sources for the non-hourly lines: NAT $/GB and ECR $0.10/GB-month (Price List files above); T3 unlimited surcharge $0.05/vCPU-hr and the 100 GB/month free internet egress: https://aws.amazon.com/ec2/pricing/on-demand/ .

## 4. Items deliberately at $0 or not used

| Item | Decision | Why / source |
|---|---|---|
| Route 53 | **Not used** (ALB weighted target groups instead; use the ALB DNS name, HTTP only). If chosen later: $0.50/hosted zone/month (not prorated; free if deleted within 12 h) + $0.40 per million queries, plus a domain registration (about $10-15/yr, not priced here) | https://aws.amazon.com/route53/pricing/ |
| NAT gateway | **Keep one NAT** (about $1.65 for 33 h) rather than public subnets for nodes/VMs: the saving is small once you pay public IPv4 ($0.005/hr each) for 6+ machines, and private subnets are the correct story for the video | Price List |
| CloudWatch | EKS control-plane logs **off** (`enabled_cluster_log_types = []`), no Container Insights (Grafana is the observability story). Log ingest would be $0.50/GB, standard alarm $0.10/month; the cost-guard does not use CloudWatch alarms | https://aws.amazon.com/cloudwatch/pricing/ |
| EKS extended support | Avoided: pin 1.36 (standard support currently 1.34-1.37 per https://docs.aws.amazon.com/eks/latest/userguide/kubernetes-versions.html); preflight checks it | $0.60/hr vs $0.10/hr |
| Load balancers created by K8s | None (no Ingress/Service type LoadBalancer; TargetGroupBinding only) so teardown cannot orphan ELBs | design |
| EBS volumes created by K8s | None (emptyDir for Prometheus/Grafana) | design |
| Secrets Manager / KMS | Not used. SSM Parameter Store standard SecureString is free | design |
| Data transfer | ALB/VM/EKS traffic stays in-VPC; internet egress is tiny (<100 GB/month free). Cross-AZ traffic is cents | https://aws.amazon.com/ec2/pricing/on-demand/ |
| Cost Explorer API | `cost-guard.sh report` calls it a few times: $0.01 per request | https://aws.amazon.com/aws-cost-management/aws-cost-explorer/pricing/ |
| Managed Grafana/Prometheus | Not used (in-cluster Grafana/Prometheus: free besides node capacity) | design |

## 5. Cost-saving levers (savings estimated on the Expected case: 29 EKS-hours, 33 NAT-hours)

| Lever | Saving | Trade-off | Recommend? |
|---|---|---|---|
| **Tear down after every session** (`scripts/teardown.sh`) | Avoids about $12.40/day idle (about $87/week) | Rebuild time about 25 min (off-camera) and DB re-seed | **Yes (mandatory)** |
| Do not use Route 53/domain | $0.50+/month + domain | HTTP only on ALB DNS name | Yes |
| Spot instances for EKS nodes (AWS advertises up to 90% off; **planning assumption 65%**, spot prices are live and not in the Price List) | about $3.1 | 2-minute interruption notice; do not use while recording | Dry runs only |
| t4g (Graviton) nodes: 2x t4g.large $0.0672 vs t3.large $0.0832 | about $0.9 | Multi-arch images; slower local builds | No |
| 3x t3.medium nodes instead of 2x t3.large ($0.1248 vs $0.1664/hr) | about $1.2 | Tighter memory; more fragile | No |
| Single NAT (already assumed) vs one per AZ | $0.05/hr per extra NAT avoided | Not HA (lab) | Already in plan |
| Public subnets, no NAT | at most about $1.7 + about $0.7 data, minus extra IPv4 charges | Worse security story | No |
| Skip genai-service, Zipkin, admin-server | negligible (RAM only) | Less demo | genai off by default |
| ECR lifecycle (keep 3 images), delete repos at final teardown | pennies | none | Yes |
| Shorter sessions: record phases back-to-back, stop VMs after phase 7 | up to $0.9-1.5 | none | Yes |

## 6. Budget alarm plan (never rely on one alarm)

1. **AWS Budgets** (created by `terraform/bootstrap`, free: notification-only budgets cost nothing; first two action-enabled budgets are free, then $0.10/day: https://aws.amazon.com/aws-cost-management/aws-budgets/pricing/):
   - Monthly cost budget **$40**: email at 60% actual ($24), 85% actual ($34), 100% forecasted.
   - Daily cost budget **$10**: email when actual > $10/day (a full environment idle overnight is about $12.4/day, so a forgotten stack trips it).
   - Tag filter is not used (needs cost-allocation tag activation and 24 h delay). Account-wide is simplest if this is a dedicated/low-traffic account; else filter by tag `Project` after activating it.
   - Budgets/billing data **lags by hours**: it is a smoke alarm, not a cap.
2. **`scripts/cost-guard.sh`** (read-only, run on Henry's machine): lists everything billable tagged `Project=petclinic-lab` (EKS clusters, EC2, NAT, ELB, RDS, EIPs) with uptime; `--watch 60` loops every 60 min and prints a loud warning when anything has been up > 8 h; `report` prints month-to-date from Cost Explorer (about $0.01 per call). Optional `--destroy-after N` prints the exact teardown command (it never destroys on its own).
3. **Calendar/phone reminder** at session start + 6 h: "Is the lab torn down?" plus the closing checkpoint (`teardown.sh` then `get-resources` returns empty).
4. **Account hygiene:** use a dedicated IAM Identity Center role limited to this region; consider enabling AWS Cost Anomaly Detection (check its pricing page first); check Billing after 24 h to confirm the numbers above.
5. A **hard cap does not exist** in AWS; the real protection is steps 2-3.

## 7. Risks to the estimate
- Leaving the full stack up: +$12.40/day. Biggest risk by far.
- EKS add-on / node failures forcing multiple rebuilds (each rebuild costs about 0.3 h of F rate = about $0.15, small).
- t3 CPU credits: 8 JVMs starting at once can burst. Mitigation: `credit_specification` default (unlimited) is kept for reliability; allowance included.
- Prices change: re-run the bulk-API pull and `cost-model.py` before approving.
- Not included: taxes, support plan, domain registration, any other activity in the account, free-tier credits (which would only reduce cost).

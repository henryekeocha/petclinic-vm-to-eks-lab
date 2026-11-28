# AWS resource list: everything Terraform will create

Region **us-east-1**, 2 AZs (us-east-1a, us-east-1b). Nothing here exists yet; nothing is created until Henry approves.
Counts below are **counted from the actual code** (2026-11-28 build; `terraform validate` + `terraform test` with mock providers pass). Confirm on Henry's machine with `terraform state list | wc -l` after each phase. Every resource is tagged `Project=petclinic-lab, Owner=henry, Phase=N, Teardown=after-recording` through provider `default_tags`.

Legend: **C** = created in phase, **D** = destroyed by. `lab` = `terraform/envs/lab` (destroyed by `scripts/teardown.sh` at the end of every recording session). `bootstrap` = `terraform/bootstrap` (persists between sessions; destroyed only by `teardown.sh --all` at the very end).

## A. Persistent stack: `terraform/bootstrap` (created once, before session A; about $0.30/month)

| # | Resource type | Count | Size / config | C | D |
|---|---|---|---|---|---|
| A1 | `aws_budgets_budget` | 2 | monthly $40 (alerts 60%/85% actual, 100% forecast), daily $10 (alert on actual) | pre-1 | `--all` |
| A2 | `aws_ecr_repository` | 8 | config-server, discovery-server, api-gateway, customers-service, vets-service, visits-service, admin-server, genai-service; scan-on-push, `force_delete=true` | pre-1 (images pushed in P3) | `--all` |
| A3 | `aws_ecr_lifecycle_policy` | 8 | keep last 3 images | pre-1 | `--all` |
| A4 | `aws_s3_bucket` + public-access-block + SSE config | 1+1+1 | artifacts bucket (jars, config-repo tarball); `force_destroy=true`; about 0.3 GB | pre-1 (objects uploaded P1 by script) | `--all` |
| | **Subtotal** | **21** | | | |

## B. Per-session stack: `terraform/envs/lab`

### Phase 1: legacy estate + ALB (feature flags `enable_legacy`, `enable_alb`)

| # | Resource type | Count | Size / config | C | D |
|---|---|---|---|---|---|
| B1 | `aws_vpc` | 1 | 10.20.0.0/16, DNS support+hostnames | P1 | end of session |
| B2 | `aws_internet_gateway` | 1 | | P1 | end of session |
| B3 | `aws_subnet` | 4 | public a/b (10.20.0.0/24, 10.20.1.0/24; ALB, NAT), private a/b (10.20.10.0/24, 10.20.11.0/24; VMs, EKS nodes, RDS); EKS role/cluster tags | P1 | end of session |
| B4 | `aws_eip` | 1 | for NAT ($0.005/hr) | P1 | end of session |
| B5 | `aws_nat_gateway` | 1 | single NAT in public-a ($0.045/hr + $0.045/GB) | P1 | end of session |
| B6 | `aws_route_table` + routes + associations | 2 + 2 + 4 | public -> IGW; private -> NAT | P1 | end of session |
| B7 | `aws_vpc_endpoint` (Gateway, S3) | 1 | free; keeps jar/image-layer traffic off NAT | P1 | end of session |
| B8 | `random_password` | 1 | DB password (lives in local state: state is git-ignored) | P1 | end of session |
| B9 | `aws_ssm_parameter` (standard tier, free) | 4 | `/petclinic/db/username`, `/petclinic/db/password` (SecureString), `/petclinic/db/host` (= DB VM IP; switched to RDS in P6, same resource), `/petclinic/genai/openai_api_key` (SecureString, "demo") | P1 | end of session |
| B10 | `aws_iam_role` + instance profile + managed attachment + inline policy | 1 + 1 + 1 + 1 | VM role: `AmazonSSMManagedInstanceCore` + inline read of artifacts bucket and `/petclinic/*` params. **No SSH keys, no public IPs** | P1 | end of session |
| B11 | `aws_security_group` + rules | 3 + 6 | web (80 from ALB), app (1024-65535 from the VPC: legacy smell, also lets Prometheus scrape), db (3306 from app SG); 3 egress-all rules | P1 | end of session |
| B12 | `aws_instance` **vm-web** | 1 | t3.small, Amazon Linux 2023, 20 GB gp3, nginx, IP 10.20.10.10 | P1 | end of session (stopped at end of P7 in session D) |
| B13 | `aws_instance` **vm-app-platform** | 1 | t3.medium, 20 GB gp3: config-server, discovery-server, api-gateway, admin-server (Corretto 17, systemd) | P1 | same |
| B14 | `aws_instance` **vm-app-services** | 1 | t3.medium, 20 GB gp3: customers, vets, visits | P1 | same |
| B15 | `aws_instance` **vm-db** | 1 | t3.small, 30 GB gp3: MySQL 8.4 Community (data volume = root volume to keep one disk) | P1 | same |
| B16 | `aws_security_group` + rules (ALB) | 1 + 2 | 80 from 0.0.0.0/0 (optionally restricted to Henry's IP via `allowed_cidr`) | P1 | end of session |
| B17 | `aws_lb` | 1 | ALB, internet-facing, 2 AZs; $0.0225/hr + 2 public IPv4 + about 1 LCU | P1 | end of session |
| B18 | `aws_lb_target_group` | 2 | `legacy-vm` (type instance, :80, health `/actuator/health` via nginx), `k8s-pods` (type ip, :8080, health `/actuator/health`; empty until P7) | P1 | end of session |
| B19 | `aws_lb_target_group_attachment` | 1 | vm-web -> `legacy-vm` | P1 | end of session |
| B20 | `aws_lb_listener` | 1 | HTTP:80, **weighted forward**: legacy `100-k8s_weight`, k8s `k8s_weight` (starts at 0) | P1; weight changed in place in P7 | end of session |
| B16b | `aws_ec2_instance_state` | 4 | power switch per VM (`running`; set to `stopped` in P7 via `legacy-power.sh`) | P1 | end of session |
| | **Phase 1 subtotal** (network 17 + secrets 5 + legacy 21 + ALB 8) | **51** | | | |

### Phase 4: EKS (`enable_eks`)

| # | Resource type | Count | Size / config | C | D |
|---|---|---|---|---|---|
| B21 | `aws_iam_role` + attachment (cluster) | 1 + 1 | `AmazonEKSClusterPolicy` | P4 | end of session |
| B22 | `aws_eks_cluster` | 1 | K8s **1.36** (standard support), `authentication_mode=API`, public endpoint restricted to Henry's /32, private endpoint on, control-plane logging **off**; $0.10/hr | P4 | end of session |
| B23 | `aws_eks_access_entry` + policy association | 0 by default | the identity that runs apply is admin automatically (`bootstrap_cluster_creator_admin_permissions`); extra admins via `admin_principal_arns` (+2 each) | P4 | end of session |
| B24 | `aws_iam_role` + attachments (nodes) | 1 + 3 | WorkerNode, CNI, ECR read-only | P4 | end of session |
| B25 | `aws_launch_template` | 1 | root volume gp3 30 GB, IMDSv2 required | P4 | end of session |
| B26 | `aws_eks_node_group` (managed) | 1 | **2x t3.large** on-demand (min 2 / desired 2 / max 3), private subnets, AL2023 AMI; creates an ASG + 2 EC2 + 2x30 GB EBS | P4 | end of session |
| B27 | `aws_eks_addon` | 4 | vpc-cni, kube-proxy, eks-pod-identity-agent (before nodes), coredns (after nodes); `bootstrap_self_managed_addons = false` | P4 | end of session |
| B28 | `aws_vpc_security_group_ingress_rule` | 1 (only if ALB on) | ALB SG -> cluster SG on 8080 (pod IP targets) | P4 | end of session |
| B29 | `aws_iam_role` + policy + attachment | 2 + 2 + 2 | Pod Identity roles: AWS Load Balancer Controller (official policy JSON), External Secrets (read `/petclinic/*` SSM only) | P4 | end of session |
| B30 | `aws_eks_pod_identity_association` | 2 | lb-controller SA, external-secrets SA | P4 | end of session |
| | **Phase 4 subtotal** (eks 13 + pod identity 8 + ALB rule 1) | **22** | | | |

Created *implicitly by EKS* (not separate Terraform resources, removed when the cluster/node group is destroyed): cluster security group, control-plane ENIs in the private subnets, node-group ASG, 2 EC2 instances, 2 EBS root volumes.

### Phase 5: Argo CD bootstrap (`enable_argocd`)

| # | Resource type | Count | Size / config | C | D |
|---|---|---|---|---|---|
| B32 | `helm_release` (argo-cd chart 10.20.0) | 1 | namespace `argocd` created by Helm; ClusterIP only, no ingress | P5 | end of session |
| B33 | `helm_release` (argocd-apps chart 2.0.10 = root Application) | 1 | points at `argocd/apps` in the repo; passes Terraform facts down | P5 | end of session |

All workloads after this (14 Argo child apps, 15 with genai; about 12 Deployments) are **Kubernetes objects, not AWS resources**. In-cluster requests (planned, fits 2x t3.large): 7 Spring services (api-gateway x2) at 320-384 Mi requests each, Zipkin 256 Mi, Argo CD about 800 Mi, Prometheus 512 Mi, Grafana 256 Mi, LB controller 128 Mi, External Secrets 150 Mi, system pods about 600 Mi: about 6 GiB of about 14.6 GiB allocatable.

### Phase 6: database and secrets (`enable_rds`)

| # | Resource type | Count | Size / config | C | D |
|---|---|---|---|---|---|
| B34 | `aws_db_subnet_group` | 1 | private a/b | P6 (created ahead of camera) | end of session |
| B35 | `aws_security_group` + rules | 1 + 3 | 3306 from the EKS cluster SG, legacy app SG, legacy db SG (for the dump) | P6 | end of session |
| B36 | `aws_db_instance` | 1 | MySQL 8.4, **db.t4g.micro**, Single-AZ, 20 GB gp3, `publicly_accessible=false`, backups 0 days, `skip_final_snapshot=true`, `deletion_protection=false` ($0.016/hr + storage) | P6 | end of session |
| B37 | `aws_ssm_parameter` `/petclinic/db/host` | 0 new (in-place update) | value changes to the RDS address when `db_target = "rds"` | P6 | n/a |
| | **Phase 6 subtotal** | **6** | | | |

### Phase 7: cutover (no new billable resources)

| # | Resource type | Count | Size / config | C | D |
|---|---|---|---|---|---|
| B38 | `aws_lb_listener` (in-place update) | 0 new | `k8s_weight` 0 -> 10 -> 50 -> 100; rollback -> 0 | P7 | n/a |
| B39 | `aws_ec2_instance_state` (in-place update) | 0 new | `legacy_power=stopped` after 100% (stops VMs, keeps EBS: about $0.01/hr) | P7 | n/a |
| B40 | target registrations (pod IPs) | dynamic | created by AWS Load Balancer Controller from `TargetGroupBinding` (no LB is created by K8s) | P7 | automatic when pods die |

### Phase 8: observability (no AWS resources)
Prometheus + Grafana run as pods (Argo apps), `emptyDir` storage, access by `kubectl port-forward`. Nothing new in AWS.

## C. Totals (counted from code)

| Stack | Terraform resources |
|---|---|
| bootstrap | 21 |
| lab after P1 (legacy + ALB) | 51 |
| lab, session B (`--eks-only`: network 17 + secrets 5 + EKS 13 + pod identity 8) | 43 |
| lab after P4 (with legacy) | 73 |
| lab after P5 | 75 |
| lab after P6 | 81 |
| lab after P7 | 81 (only in-place changes) |
| **All** | **102** (first draft estimated about 108) |

Note: `network` and `ssm-secrets` are always on in the lab root, so any lab apply creates the VPC and the NAT gateway.

## D. What is deliberately NOT created
No Route 53 zone/records, no ACM certificate/domain, no Secrets Manager/KMS CMK, no CloudWatch log groups or alarms, no ElastiCache/OpenSearch, no Ingress/NLB, no PVC/EBS CSI, no VPC interface endpoints, no key pairs, no second NAT, no Multi-AZ RDS, no Fargate, no S3 backend/DynamoDB for state (state is local, git-ignored), no EKS Auto Mode.

## E. Teardown order and verification (`scripts/teardown.sh`)
1. No Kubernetes clean-up is needed first (nothing in Kubernetes owns AWS resources); `terraform destroy` on `envs/lab` removes everything in section B in dependency order (Argo releases -> node group -> cluster -> RDS -> ALB -> VMs -> NAT -> VPC).
2. Verification: `aws resourcegroupstaggingapi get-resources --tag-filters Key=Project,Values=petclinic-lab` returns only bootstrap resources (or nothing after `--all`); `scripts/cost-guard.sh` prints "nothing billable running".
3. Known destroy gotchas handled in code: ENIs left by the VPC CNI/LB controller can delay subnet deletion (script retries and lists blockers), ECR `force_delete`, S3 `force_destroy`.

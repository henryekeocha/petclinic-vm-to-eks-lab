# Phase 4: Terraform the EKS cluster

**Goal:** EKS from readable, hand-written Terraform.
```bash
cd terraform/envs/lab && terraform test      # optional: all phases planned against mocks, $0
scripts/apply-phase.sh 4 --eks-only          # session B (no legacy VMs); ~12-15 min
scripts/verify/phase-4.sh
# demo: edit node_desired = 3 -> terraform plan shows 1 change -> set back
```
**Files to show:** `terraform/envs/lab/versions.tf`, `variables.tf` (phase flags), `main.tf` (module "eks"), `terraform/modules/eks/{main,nodegroup,addons,access,iam}.tf`, `terraform/modules/eks-pod-identity/main.tf`, `terraform/modules/network/main.tf` (NAT = biggest fixed cost).

**Checkpoint:** 2 nodes Ready, coredns/kube-proxy/aws-node/eks-pod-identity-agent Running.

**Troubleshooting:** `kubectl` "Unauthorized" = run `aws eks update-kubeconfig ...` with the same identity that ran apply. Nodes NotReady = vpc-cni add-on not active yet.

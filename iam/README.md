# iam/: least-privilege permissions for the lab's Terraform user

Four small policies instead of one big one, because AWS caps a managed policy at **6,144 characters** and a user can have 10.
Create them as policies named `lab-tf-1-...` to `lab-tf-4-...` (never `petclinic-*`) and attach **all four** to the dedicated IAM user (`petclinic-lab-terraform`). Full steps and reasoning: [docs/aws-access.md](../docs/aws-access.md).

| File | What it covers |
|---|---|
| `petclinic-lab-policy-1-ec2-network.json` | VPC, subnets, NAT, route tables, security groups, EC2 VMs, launch templates. Changes only things tagged `Project=petclinic-lab` |
| `petclinic-lab-policy-2-elb-eks-rds.json` | Load balancer, EKS, RDS (name prefix `petclinic-*`), SSM commands on tagged VMs |
| `petclinic-lab-policy-3-iam-data.json` | IAM roles/policies/instance profiles named `petclinic-*`, SSM parameters `/petclinic/*`, the lab S3 bucket, the 8 ECR repos, the two lab budgets |
| `petclinic-lab-policy-4-guardrails.json` | Only **Deny** rules: region lock, no billing/org/users/keys, no removing the tag, small VM and database sizes only |

The JSON has no account ID in it (ARNs use `*` for the account), so the files are safe to commit and can be pasted as they are.

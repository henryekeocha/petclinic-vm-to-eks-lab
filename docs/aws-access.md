# AWS access for the lab (least privilege)

Terraform runs **from the box** as one dedicated IAM user, `petclinic-lab-terraform`, using an access key. That user can only create, change and delete things that belong to this lab. It cannot touch the rest of the account.

> Nothing in this repo contains a key, an account ID, or an email. Keys live in the vault and in `~/.aws/credentials` on the box (outside the repo).

## 1. What the policy allows, and what it protects

Everything is **us-east-1 only** (a Deny blocks every other region).

| Area | Allowed | How it is fenced in |
|---|---|---|
| EC2 / VPC (policy 1) | Create VPC, subnets, NAT, route tables, security groups, VMs, launch templates | New things **must carry the tag** `Project=petclinic-lab` when created. Changing or deleting is allowed **only on things that already carry that tag**. Existing resources have no such tag, so they can't be changed, and the user can't add the tag to them |
| Load balancer, EKS, RDS (policy 2) | Create/change/delete the ALB, EKS cluster, node group, add-ons, access entries, Pod Identity links, RDS instance | Names must start with `petclinic-`. Creates also need the tag (ELB, EKS, RDS support it) |
| SSM commands (policy 2) | Run commands and port-forward on lab VMs (used by `assess.sh`, `migrate-db.sh`) | Only on instances tagged `Project=petclinic-lab`, only the two documents `AWS-RunShellScript` and `AWS-StartPortForwardingSession` |
| IAM (policy 3) | Roles, policies and instance profiles for the lab | **Only names starting `petclinic-`.** Attaching managed policies is limited to an allow-list of 5 AWS ones plus `petclinic-*` policies. `PassRole` only for `petclinic-*` roles, only to EC2, EKS and EKS Pod Identity. Only the GitHub OIDC provider may be created/changed |
| SSM parameters, KMS | `/petclinic/*` only. KMS only through SSM using the AWS-managed `alias/aws/ssm` key | Path prefix; KMS condition |
| S3 | Only buckets named `petclinic-lab-artifacts-*` | Name prefix |
| ECR | Only repositories named `petclinic/*` (the 8 images) | Name prefix; creates need the tag |
| Budgets | View/modify only `petclinic-monthly` and `petclinic-daily` | Exact ARNs |
| Read-only | `Describe*`/`List*` for EC2, ELB, EKS, RDS | Needed by Terraform to refresh state. **This does let the user read (not change) other resources' metadata.** Describe calls can't be tag-scoped |

Hard **Deny** rules (policy 4) that no other policy can override:
- any region other than us-east-1 (except account-wide IAM, Budgets and STS);
- Billing, Cost Explorer, Organizations, Account, Identity Center;
- creating IAM users, groups, console passwords or access keys (so the lab user can't make a bigger user);
- removing the `Project` tag from anything;
- any VM size other than t3.small/medium/large, and any database other than `db.t4g.micro`, single-AZ, not public (this also caps the bill).

Because Cost Explorer is denied, `scripts/cost-guard.sh report` (month-to-date cost) will not work. Everything else in cost-guard works, and Henry can watch the Billing page himself.

## 2. Where AWS does NOT let us scope by tag (honest limits)

- **IAM** roles/policies/instance profiles are fenced by **name prefix** (`petclinic-*`), not by tag. If an unrelated role already starts with `petclinic-`, the lab user could change it. Check first: `aws iam list-roles --query "Roles[?starts_with(RoleName,'petclinic-')]"`.
- **IAM privilege escalation is reduced, not eliminated.** The user can create a `petclinic-*` role with an inline policy. The deny rules keep it from creating users or keys, and attachments are allow-listed, but a role with a broad inline policy is possible. The key is meant to be held only by the box and used only for the lab. Stronger option: add a permissions boundary (not built; it would touch five modules).
- **S3, SSM parameters, ECR** are fenced by name/path, not tag (bucket and parameter tagging isn't checkable on create the way EC2 is).
- **Network interfaces** created with a VM can't be tag-checked at creation, so they are allowed untagged (they're new objects, not changes to existing ones).
- **Describe/List** calls are account-wide reads (see above).
- **EKS-made objects** (the cluster security group, node instances) are created by EKS itself, not by this user. The one we edit (the cluster security group, to let the load balancer reach pods) is allowed by its `aws:eks:cluster-name=petclinic-eks` tag instead of `Project`.
- **OIDC provider**: its ARN is the GitHub URL, not `petclinic-*`, so it's fenced by that exact URL. It's one per account. Only create it if the account doesn't already have it (section 5).
- **Not tested against a real account.** The policy was written from the Terraform code and AWS's documented condition keys; no AWS call was made. Expect a small number of `AccessDenied` messages in the **dry run**; each names the action to add. Fix the policy, re-attach, retry. The dry run is cheap (about $5-8 at the top end).

## 3. One-time setup (Henry, in the AWS console; about 10 minutes)

Use a console login that can manage IAM (this is the only step that needs MFA/console).

1. **Check there's no clash:** IAM → Roles → search `petclinic` → expect none. (Optional: IAM → Identity providers → is `token.actions.githubusercontent.com` already there? Note yes/no for section 5.)
2. **Create four policies.** IAM → Policies → Create policy → JSON tab → paste a file from `iam/` → name it exactly:
   - `lab-tf-1-ec2-network` ← `iam/petclinic-lab-policy-1-ec2-network.json`
   - `lab-tf-2-elb-eks-rds` ← `iam/petclinic-lab-policy-2-elb-eks-rds.json`
   - `lab-tf-3-iam-data` ← `iam/petclinic-lab-policy-3-iam-data.json`
   - `lab-tf-4-guardrails` ← `iam/petclinic-lab-policy-4-guardrails.json`

   (Do **not** name them `petclinic-*`: the lab user may edit policies with that prefix, and it must never be able to edit its own permissions. `lab-tf-*` is outside everything it can touch.)
3. **Create the user:** IAM → Users → Create user → name `petclinic-lab-terraform` → **do not** enable console access → Next → Attach policies directly → tick all four → Create.
4. **Create an access key:** the user → Security credentials → Create access key → use case "Command Line Interface (CLI)" → create. Copy the **Access key ID** and **Secret access key** once.
5. **Put them in the vault** (suggested entry **`AWS petclinic-lab-terraform`**, fields below), then close the page.

   | Vault field | Value |
   |---|---|
   | `AWS_ACCESS_KEY_ID` | the access key ID |
   | `AWS_SECRET_ACCESS_KEY` | the secret |
   | `AWS_DEFAULT_REGION` | `us-east-1` |

6. **On the box** (a person or the vault integration; never in chat, never in the repo): create `~/.aws/credentials` with mode 600:
   ```ini
   [petclinic-lab]
   aws_access_key_id = ...
   aws_secret_access_key = ...
   region = us-east-1
   ```
   and use `export AWS_PROFILE=petclinic-lab` (or `AWS_PROFILE=petclinic-lab` in the git-ignored `.env`).
7. **Check it's the right user** (first AWS call ever made; read-only): `aws sts get-caller-identity` → the ARN must end in `user/petclinic-lab-terraform`. **Keep this output off screen**: it shows the account ID.
8. **Billing alert email:** AWS Budgets will email the address in the git-ignored `terraform/bootstrap/terraform.tfvars`. The first email from AWS may need a confirmation click.
9. **First EKS node group in this account?** EKS needs the role `AWSServiceRoleForAmazonEKSNodegroup`. If the account has never had a managed node group, create it once (free, account-wide) before `apply-phase.sh 4`: `aws iam create-service-linked-role --aws-service-name eks-nodegroup.amazonaws.com`. Without it, EKS refuses the node group because it can't look up a role that doesn't exist yet.

**After the lab:** delete the access key (IAM → user → Security credentials → Delete), or delete the user. Teardown (`scripts/teardown.sh --all`) removes the lab resources, not the user or policies.

## 4. Network access (Kubernetes API and the demo app)

- Terraform's Helm step and `kubectl` call the EKS API **from the box**, so the box's public IP must be in `admin_cidrs`. The same IP goes in `alb_allowed_cidrs`, because `verify` scripts `curl` the app from the box. Run `scripts/set-my-ip.sh` before each session; it writes both into the git-ignored `terraform/envs/lab/terraform.tfvars` (add a viewer's IP as an argument if someone else needs to open the app).
- If the box's IP changes between sessions, run the script again. If it changes **during** a session, `kubectl` gets a timeout: re-run the script and `scripts/apply-phase.sh 4`.

## 5. Building and pushing images without Docker on the box

The box has no Docker. Two ways:

**A. GitHub Actions + OIDC (recommended; $0, no stored keys).**
- Terraform: `terraform/bootstrap/github-oidc.tf`, **off by default** (`enable_github_actions = false`). When on, it creates one IAM role `petclinic-gha-ecr` that GitHub can assume **only** for `henryekeocha/petclinic-vm-to-eks-lab` on `main`, and that can **only push to the 8 ECR repos**. It adds the GitHub OIDC provider unless you set `create_github_oidc_provider = false` and `github_oidc_provider_arn = "<existing>"`.
- Workflow: `docs/ci/build-images.yml.example` (manual trigger only). Copy it to `.github/workflows/` to use it, and set repo **variables** `AWS_ROLE_ARN` (from `terraform output github_actions_role_arn`) and `ECR_REGISTRY` (from `terraform output ecr_registry`). Neither is a secret, but both contain the account ID, so don't show them.
- Steps: set `enable_github_actions = true` in the git-ignored `terraform/bootstrap/terraform.tfvars` → `scripts/apply-phase.sh 0` → add the two variables → run the workflow from the Actions tab. Pushing a workflow file needs a token with the `workflow` scope.
- The VMs also need the Java jars in S3 (`scripts/upload-artifacts.sh`). Build them on the box with `scripts/build-and-push.sh --jars` (needs JDK 17 + the upstream source; the box has no JDK installed yet, but one can be added), or let Henry build locally.

**B. Henry builds locally** (Docker Desktop): `scripts/build-and-push.sh --jars --images --push`, using his own AWS login or the lab key.

(Daemonless builders such as buildah or kaniko could also work on the box; not tried.)

## 6. Which parts of the demo use which identity

| Who | Identity | Used for |
|---|---|---|
| Terraform, `scripts/*.sh` on the box | `petclinic-lab-terraform` (this doc) | creating/destroying the lab |
| `kubectl`, Helm provider | the same user, as cluster admin (it created the cluster) | Argo CD install |
| VMs | role `petclinic-legacy-vm` (SSM + read lab bucket + `/petclinic/*`) | boot scripts, DB password |
| AWS Load Balancer Controller, External Secrets pods | EKS Pod Identity roles (no keys) | register pod IPs, read SSM |
| GitHub Actions (optional) | `petclinic-gha-ecr` (OIDC) | push images |

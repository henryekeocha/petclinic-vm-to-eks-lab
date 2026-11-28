# Pricing sources (us-east-1, on-demand, USD)

Looked up 2026-11-28 from the **AWS Price List bulk API** (official machine-readable source behind the pricing pages).
Re-run before recording: prices change.

| Service | Bulk API file (version) | Public pricing page |
|---|---|---|
| EC2 (t3.* hourly, gp3 $/GB-mo, NAT gateway $/hr + $/GB) | https://pricing.us-east-1.amazonaws.com/offers/v1.0/aws/AmazonEC2/current/us-east-1/index.json (v20261124231417) | https://aws.amazon.com/ec2/pricing/on-demand/ , https://aws.amazon.com/ebs/pricing/ |
| EKS ($/cluster-hr, extended support) | https://pricing.us-east-1.amazonaws.com/offers/v1.0/aws/AmazonEKS/current/us-east-1/index.json (v20261111153557) | https://aws.amazon.com/eks/pricing/ |
| ELB (ALB hr + LCU) | https://pricing.us-east-1.amazonaws.com/offers/v1.0/aws/AWSELB/current/us-east-1/index.json (v20261125185832) | https://aws.amazon.com/elasticloadbalancing/pricing/ |
| Public IPv4 ($/hr) | https://pricing.us-east-1.amazonaws.com/offers/v1.0/aws/AmazonVPC/current/us-east-1/index.json (v20261125055256) | https://aws.amazon.com/vpc/pricing/ |
| ECR | https://pricing.us-east-1.amazonaws.com/offers/v1.0/aws/AmazonECR/current/us-east-1/index.json (v20261127152812) | https://aws.amazon.com/ecr/pricing/ |
| RDS MySQL (db.t4g.micro, gp3) | https://pricing.us-east-1.amazonaws.com/offers/v1.0/aws/AmazonRDS/current/us-east-1/index.json (v20261127003842) | https://aws.amazon.com/rds/mysql/pricing/ |
| Route 53 | https://pricing.us-east-1.amazonaws.com/offers/v1.0/aws/AmazonRoute53/current/us-east-1/index.json (v20261118191548) | https://aws.amazon.com/route53/pricing/ |
| CloudWatch | https://pricing.us-east-1.amazonaws.com/offers/v1.0/aws/AmazonCloudWatch/current/us-east-1/index.json (v20261125150240) | https://aws.amazon.com/cloudwatch/pricing/ |
| Budgets | n/a | https://aws.amazon.com/aws-cost-management/aws-budgets/pricing/ |
| Spot | n/a (spot prices are live, not in the price list) | https://aws.amazon.com/ec2/spot/ |

## Extracted rates used in `scripts/cost-model.py`

| Item | Rate |
|---|---|
| EKS cluster (standard support) | $0.10/hr; extended support adds $0.50/hr (= $0.60/hr total) |
| t3.small / t3.medium / t3.large | $0.0208 / $0.0416 / $0.0832 per hr |
| t4g.medium / t4g.large (alt.) | $0.0336 / $0.0672 per hr |
| t3.xlarge, m5.large, c5.large (reference) | $0.1664 / $0.096 / $0.085 per hr |
| EBS gp3 | $0.08 per GB-month (gp2 $0.10) |
| NAT gateway | $0.045/hr + $0.045 per GB processed |
| Public IPv4 address | $0.005/hr each (in-use or idle) |
| ALB | $0.0225/hr + $0.008 per LCU-hr |
| NLB (alt.) | $0.0225/hr + $0.006 per LCU-hr |
| ECR storage | $0.10 per GB-month |
| RDS MySQL db.t4g.micro Single-AZ | $0.016/hr; gp3 storage $0.115 per GB-month |
| Route 53 | $0.50 per hosted zone per month (not prorated; free if deleted within 12 h); standard queries $0.40 per million |
| CloudWatch | logs ingest $0.50/GB, storage $0.03/GB-mo, standard alarm $0.10/month |
| T3 unlimited CPU-credit surcharge | $0.05 per vCPU-hr |
| Data transfer out to internet | first 100 GB/month free (aggregate across AWS) |
| AWS Budgets | notifications free; first 2 action-enabled budgets free, then $0.10/day each |

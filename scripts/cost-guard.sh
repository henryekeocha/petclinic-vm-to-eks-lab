#!/usr/bin/env bash
# READ-ONLY money watchdog. It never creates or deletes anything.
#   cost-guard.sh               what is running right now, and for how long
#   cost-guard.sh --watch 60    repeat every 60 minutes, shout after MAX_HOURS
#   cost-guard.sh report        month-to-date spend from Cost Explorer (~$0.01 per call)
source "$(dirname "$0")/lib.sh"
need aws python3
MAX_HOURS="${MAX_HOURS:-8}"

hours_since() { python3 -c "import sys,datetime as d; t=d.datetime.fromisoformat(sys.argv[1].replace('Z','+00:00')); print(round((d.datetime.now(d.timezone.utc)-t).total_seconds()/3600,1))" "$1"; }

check_once() {
  local found=0 longest=0 h
  say "$(date '+%Y-%m-%d %H:%M %Z')  Billable lab resources in $AWS_REGION"

  # EKS clusters ($0.10/h each)
  for c in $(aws eks list-clusters --query 'clusters[?starts_with(@, `petclinic`)]' --output text); do
    t=$(aws eks describe-cluster --name "$c" --query cluster.createdAt --output text); h=$(hours_since "$t")
    echo "  EKS cluster   $c   up ${h}h"; found=1; longest=$(python3 -c "print(max($longest,$h))")
  done
  # EC2 instances (VMs + nodes)
  while read -r id type launch name; do
    [[ -z "$id" ]] && continue
    h=$(hours_since "$launch"); echo "  EC2 $type   $id ($name)   up ${h}h"; found=1
    longest=$(python3 -c "print(max($longest,$h))")
  done < <(aws ec2 describe-instances \
      --filters "Name=instance-state-name,Values=running" "Name=tag:Project,Values=$PROJECT_TAG" \
                "Name=tag:Name,Values=petclinic*" \
      --query 'Reservations[].Instances[].[InstanceId,InstanceType,LaunchTime,Tags[?Key==`Name`]|[0].Value]' --output text)
  # Node-group instances are tagged by EKS, not by us: count them too.
  n=$(aws ec2 describe-instances --filters "Name=instance-state-name,Values=running" "Name=tag:eks:cluster-name,Values=petclinic-eks" \
      --query 'length(Reservations[].Instances[])' --output text)
  [[ "$n" != "0" ]] && { echo "  EKS nodes running: $n"; found=1; }
  # NAT gateways ($0.045/h + data)
  for id in $(aws ec2 describe-nat-gateways --filter "Name=state,Values=available" "Name=tag:Project,Values=$PROJECT_TAG" --query 'NatGateways[].NatGatewayId' --output text); do
    echo "  NAT gateway   $id"; found=1
  done
  # Load balancers
  for lb in $(aws elbv2 describe-load-balancers --query 'LoadBalancers[?starts_with(LoadBalancerName, `petclinic`)].LoadBalancerName' --output text); do
    echo "  ALB           $lb"; found=1
  done
  # RDS
  for db in $(aws rds describe-db-instances --query 'DBInstances[?starts_with(DBInstanceIdentifier, `petclinic`)].DBInstanceIdentifier' --output text); do
    echo "  RDS           $db"; found=1
  done

  if [[ $found == 0 ]]; then ok "nothing billable running (bootstrap ECR/S3/budgets cost pennies)"; return 0; fi
  echo "  Full lab burns about \$0.52/hour (\$12.40/day). Teardown: scripts/teardown.sh"
  if python3 -c "import sys; sys.exit(0 if $longest >= $MAX_HOURS else 1)"; then
    warn "Something has been up ${longest}h (limit ${MAX_HOURS}h). TEAR DOWN: scripts/teardown.sh"
    return 2
  fi
}

case "${1:-}" in
  report)
    start=$(date -u +%Y-%m-01); end=$(python3 -c "import datetime as d; print((d.date.today()+d.timedelta(days=1)).isoformat())")
    say "Month-to-date cost (Cost Explorer, about \$0.01 per request; data lags by hours)"
    aws ce get-cost-and-usage --time-period "Start=$start,End=$end" --granularity MONTHLY --metrics UnblendedCost \
      --group-by Type=DIMENSION,Key=SERVICE \
      --query 'ResultsByTime[0].Groups[?Metrics.UnblendedCost.Amount>`0.005`].[Keys[0],Metrics.UnblendedCost.Amount]' --output table
    ;;
  --watch)
    every="${2:-60}"
    while true; do check_once || true; sleep $((every * 60)); done
    ;;
  *) check_once ;;
esac

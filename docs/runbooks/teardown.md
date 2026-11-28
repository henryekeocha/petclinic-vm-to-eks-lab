# Runbook: teardown

End of every session: `scripts/teardown.sh` (type `destroy`). Final: `scripts/teardown.sh --all`.

Check: the script prints leftovers tagged `Project=petclinic-lab` and runs `scripts/cost-guard.sh`. Expected: nothing (or only bootstrap ECR/S3/budgets before `--all`).

If destroy stalls on subnets/VPC: an ENI is still attached (usually from a node or the load balancer being deleted). Wait 2-3 minutes and re-run; list blockers with
`aws ec2 describe-network-interfaces --filters Name=vpc-id,Values=<vpc-id> --query 'NetworkInterfaces[].[NetworkInterfaceId,Description,Status]'`.

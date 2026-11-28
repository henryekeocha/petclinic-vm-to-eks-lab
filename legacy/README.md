# legacy/: the "VMware-style" estate

Everything that runs ON the four EC2 VMs. Terraform (`terraform/modules/legacy-vms`) only boots them with `bootstrap/vm.sh.tftpl`; that script downloads `legacy-bundle.tgz` (this folder, packed by `scripts/upload-artifacts.sh`) and runs `bin/setup-<role>.sh`.

| VM | IP | Size | Runs |
|---|---|---|---|
| web | 10.20.10.10 | t3.small | nginx (`nginx/nginx.conf`) |
| app-platform | 10.20.10.11 | t3.medium | config-server, discovery-server, api-gateway, admin-server |
| app-services | 10.20.10.12 | t3.medium | customers-service, vets-service, visits-service |
| db | 10.20.10.13 | t3.small | MySQL 8.4 Community |

Folders: `bootstrap/` (user-data), `bin/` (setup scripts), `systemd/` (units), `nginx/`, `mysql/`, `config-repo/` (pinned Spring Cloud Config files).
Access: `aws ssm start-session --target <instance-id>` (no SSH keys, no public IPs).

# module: legacy-vms

**Status:** built. **Phase(s):** 1,7

4 EC2 VMs (web/nginx, app-platform, app-services, db), SSM instance role (no SSH, no public IPs), security groups, user-data rendering, optional power state (stopped after cutover).

**Files:** main.tf, iam.tf, security.tf, variables.tf, outputs.tf (user-data template lives in legacy/bootstrap/vm.sh.tftpl)

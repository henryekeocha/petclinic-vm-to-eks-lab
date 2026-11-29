# ------------------------------------------------------------------
# legacy-vms: four "VMware-style" virtual machines.
# Fixed IPs, hand-made host files, systemd units: the old way.
# ------------------------------------------------------------------

# Latest Amazon Linux 2023 image, looked up by name (no hard-coded AMI IDs).
data "aws_ssm_parameter" "al2023" {
  name = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64"
}

locals {
  # One line per VM: size, fixed IP, disk size (GB), firewall group.
  vms = {
    web          = { type = var.instance_types.web, ip = var.ips.web, disk = 20, sg = "web" }
    app-platform = { type = var.instance_types.app, ip = var.ips.app_platform, disk = 20, sg = "app" }
    app-services = { type = var.instance_types.app, ip = var.ips.app_services, disk = 20, sg = "app" }
    db           = { type = var.instance_types.db, ip = var.ips.db, disk = 30, sg = "db" }
  }

  # Values every boot script gets.
  template_vars = {
    region      = var.region
    bucket      = var.artifacts_bucket
    ssm_prefix  = var.ssm_prefix
    hosts_block = local.hosts_block
  }

  # The old-school phone book every VM gets in /etc/hosts.
  hosts_block = <<-EOT
    ${var.ips.app_platform} config-server discovery-server api-gateway admin-server
    ${var.ips.app_services} customers-service vets-service visits-service
    ${var.ips.db} mysql-server
  EOT
}

resource "aws_instance" "vm" {
  for_each = local.vms

  ami                         = data.aws_ssm_parameter.al2023.value
  instance_type               = each.value.type
  subnet_id                   = var.subnet_id
  private_ip                  = each.value.ip # a fixed IP, like a VMware VM
  associate_public_ip_address = false         # nobody on the internet can reach it
  vpc_security_group_ids      = [aws_security_group.vm[each.value.sg].id]
  iam_instance_profile        = aws_iam_instance_profile.vm.name

  # The boot script: installs Java/nginx/MySQL and the systemd units.
  user_data                   = templatefile("${var.bootstrap_dir}/vm.sh.tftpl", merge(local.template_vars, { role = each.key }))
  user_data_replace_on_change = true

  metadata_options {
    http_tokens = "required" # IMDSv2 only (safer)
  }

  root_block_device {
    volume_type = "gp3"
    volume_size = each.value.disk
    encrypted   = true
  }

  tags = { Name = "${var.name}-vm-${each.key}", Role = each.key }

  # The boot script needs to reach S3 and dnf, so open the way out first.
  depends_on = [aws_vpc_security_group_egress_rule.all]
}

# After the cutover we power the VMs off but keep them for a fast way back.
resource "aws_ec2_instance_state" "vm" {
  for_each    = aws_instance.vm
  instance_id = each.value.id
  state       = var.power_state # "running" or "stopped"
}

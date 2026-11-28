variable "name" {
  type = string
}

variable "region" {
  type = string
}

variable "vpc_id" {
  type = string
}

variable "vpc_cidr" {
  type = string
}

variable "subnet_id" {
  description = "Private subnet for all four VMs (one 'data center' rack)."
  type        = string
}

variable "ips" {
  description = "Fixed private IPs for the VMs."
  type = object({
    web          = string
    app_platform = string
    app_services = string
    db           = string
  })
}

variable "instance_types" {
  description = "VM sizes."
  type = object({
    web = string
    app = string
    db  = string
  })
  default = {
    web = "t3.small"
    app = "t3.medium"
    db  = "t3.small"
  }
}

variable "artifacts_bucket" {
  description = "S3 bucket with jars and the legacy bundle (from terraform/bootstrap)."
  type        = string
}

variable "ssm_prefix" {
  type = string
}

variable "ssm_parameter_arn_prefix" {
  type = string
}

variable "bootstrap_dir" {
  description = "Folder with the *.sh.tftpl boot scripts."
  type        = string
}

variable "allow_from_alb" {
  description = "Open port 80 on the web VM to the load balancer."
  type        = bool
  default     = true
}

variable "alb_security_group_id" {
  description = "Load balancer security group (null if no ALB)."
  type        = string
  default     = null
}

variable "power_state" {
  description = "running or stopped."
  type        = string
  default     = "running"

  validation {
    condition     = contains(["running", "stopped"], var.power_state)
    error_message = "power_state must be running or stopped."
  }
}

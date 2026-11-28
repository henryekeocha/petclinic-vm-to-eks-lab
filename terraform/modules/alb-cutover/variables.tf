variable "name" {
  type = string
}

variable "vpc_id" {
  type = string
}

variable "vpc_cidr" {
  type = string
}

variable "public_subnet_ids" {
  type = list(string)
}

variable "attach_legacy" {
  description = "Register the legacy nginx VM in the legacy target group."
  type        = bool
  default     = true
}

variable "web_instance_id" {
  description = "The legacy nginx VM (null when the legacy estate is gone)."
  type        = string
  default     = null
}

variable "allowed_cidrs" {
  description = "Who may reach the ALB on port 80."
  type        = list(string)
  default     = ["0.0.0.0/0"]
}

variable "k8s_weight" {
  description = "Percent of traffic sent to Kubernetes (0-100)."
  type        = number
  default     = 0

  validation {
    condition     = var.k8s_weight >= 0 && var.k8s_weight <= 100 && floor(var.k8s_weight) == var.k8s_weight
    error_message = "k8s_weight must be a whole number from 0 to 100."
  }
}

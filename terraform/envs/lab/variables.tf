# ---------------- General ----------------
variable "region" {
  type    = string
  default = "us-east-1"
}

variable "name" {
  description = "Prefix for every resource name."
  type        = string
  default     = "petclinic"
}

variable "owner" {
  description = "Goes into the Owner tag."
  type        = string
  default     = "henry"
}

variable "vpc_cidr" {
  type    = string
  default = "10.20.0.0/16"
}

# ---------------- Phase flags (the light switches) ----------------
variable "enable_legacy" {
  description = "Phase 1: the four legacy VMs."
  type        = bool
  default     = false
}

variable "enable_alb" {
  description = "Phase 1: the load balancer with the weighted listener."
  type        = bool
  default     = false
}

variable "enable_eks" {
  description = "Phase 4: the EKS cluster and nodes."
  type        = bool
  default     = false
}

variable "enable_argocd" {
  description = "Phase 5: Argo CD and the root app."
  type        = bool
  default     = false

  validation {
    condition     = !var.enable_argocd || var.enable_eks
    error_message = "enable_argocd needs enable_eks = true."
  }
}

variable "enable_rds" {
  description = "Phase 6: the RDS MySQL database."
  type        = bool
  default     = false
}

variable "db_target" {
  description = "Which database the services use: vm (legacy MySQL VM) or rds."
  type        = string
  default     = "vm"

  validation {
    condition     = contains(["vm", "rds"], var.db_target)
    error_message = "db_target must be vm or rds."
  }
  validation {
    condition     = var.db_target == "vm" || var.enable_rds
    error_message = "db_target = rds needs enable_rds = true."
  }
}

variable "k8s_weight" {
  description = "Phase 7: percent of traffic sent to Kubernetes (0-100)."
  type        = number
  default     = 0

  validation {
    condition     = var.k8s_weight >= 0 && var.k8s_weight <= 100
    error_message = "k8s_weight is a percentage: 0 to 100."
  }
}

variable "legacy_power" {
  description = "Phase 7: running or stopped (stopped VMs keep their disks)."
  type        = string
  default     = "running"
}

# ---------------- EKS ----------------
variable "kubernetes_version" {
  description = "Keep this in EKS standard support (extended support is $0.60/h)."
  type        = string
  default     = "1.36"
}

variable "admin_cidrs" {
  description = "Your public IP as x.x.x.x/32: may reach the Kubernetes API."
  type        = list(string)
  default     = []

  validation {
    condition     = !var.enable_eks || length(var.admin_cidrs) > 0
    error_message = "Set admin_cidrs (your IP/32) before enable_eks = true."
  }
}

variable "admin_principal_arns" {
  description = "Extra IAM roles that get cluster-admin."
  type        = list(string)
  default     = []
}

variable "node_instance_types" {
  type    = list(string)
  default = ["t3.large"]
}

variable "node_capacity_type" {
  description = "ON_DEMAND when recording, SPOT for cheap dry runs."
  type        = string
  default     = "ON_DEMAND"
}

variable "node_desired" {
  type    = number
  default = 2
}

# ---------------- ALB ----------------
variable "alb_allowed_cidrs" {
  description = "Who may open the app. Use your IP/32 to keep it private."
  type        = list(string)
  default     = ["0.0.0.0/0"]
}

# ---------------- GitOps / images ----------------
variable "repo_url" {
  description = "Git URL of YOUR copy of this repo (Argo CD reads it)."
  type        = string
  default     = "https://github.com/henryekeocha/petclinic-vm-to-eks-lab.git"
}

variable "target_revision" {
  type    = string
  default = "main"
}

variable "image_tag" {
  description = "Image tag pushed by scripts/build-and-push.sh."
  type        = string
  default     = "lab"
}

variable "genai_enabled" {
  description = "Deploy genai-service (needs a real OpenAI key in SSM)."
  type        = bool
  default     = false
}

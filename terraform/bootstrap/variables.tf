variable "region" {
  type    = string
  default = "us-east-1"
}

variable "name" {
  type    = string
  default = "petclinic"
}

variable "owner" {
  type    = string
  default = "henry"
}

variable "alert_email" {
  description = "Where budget alerts go. Placeholder: change it before apply."
  type        = string
  default     = "CHANGE-ME@example.com"

  validation {
    condition     = can(regex("^[^@\\s]+@[^@\\s]+\\.[^@\\s]+$", var.alert_email))
    error_message = "alert_email must be an email address."
  }
}

variable "monthly_budget_usd" {
  type    = string
  default = "40"
}

variable "daily_budget_usd" {
  type    = string
  default = "10"
}

# ---- Optional: let GitHub Actions build and push the images (no Docker needed on the box) ----
variable "enable_github_actions" {
  description = "Create an IAM role GitHub Actions can assume to push images to the 8 ECR repos. Off by default. Costs $0."
  type        = bool
  default     = false
}

variable "github_repo" {
  description = "owner/name of the repo whose main branch may assume the role."
  type        = string
  default     = "henryekeocha/petclinic-vm-to-eks-lab"
}

variable "create_github_oidc_provider" {
  description = "Create the account-wide GitHub OIDC provider. Set false if the account already has one (then set github_oidc_provider_arn)."
  type        = bool
  default     = true
}

variable "github_oidc_provider_arn" {
  description = "ARN of an existing GitHub OIDC provider (only used when create_github_oidc_provider = false)."
  type        = string
  default     = ""
}

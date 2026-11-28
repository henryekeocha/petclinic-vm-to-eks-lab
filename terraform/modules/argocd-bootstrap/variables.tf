variable "argocd_chart_version" {
  type    = string
  default = "10.20.0"
}

variable "argocd_apps_chart_version" {
  type    = string
  default = "2.0.10"
}

variable "argocd_values_file" {
  description = "Path to argocd/bootstrap/values.yaml."
  type        = string
}

variable "repo_url" {
  description = "Git repo Argo CD watches (must be reachable by the cluster)."
  type        = string
}

variable "target_revision" {
  type    = string
  default = "main"
}

variable "app_values" {
  description = "Values handed to the argocd/apps chart."
  type        = any
}

variable "name" {
  description = "Prefix for resource names."
  type        = string
}

variable "region" {
  description = "AWS region (used for the S3 endpoint name)."
  type        = string
}

variable "cidr" {
  description = "VPC address range."
  type        = string
  default     = "10.20.0.0/16"
}

variable "cluster_name" {
  description = "EKS cluster name, used in subnet tags."
  type        = string
}

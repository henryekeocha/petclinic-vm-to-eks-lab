variable "cluster_name" {
  type = string
}

variable "ssm_parameter_arn_prefix" {
  description = "arn:aws:ssm:REGION:ACCOUNT:parameter/petclinic"
  type        = string
}

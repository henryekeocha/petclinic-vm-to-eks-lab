variable "name" {
  type = string
}

variable "vpc_id" {
  type = string
}

variable "subnet_ids" {
  type = list(string)
}

variable "allowed_security_groups" {
  description = "Map of label => security group ID allowed to reach MySQL."
  type        = map(string)
}

variable "engine_version" {
  type    = string
  default = "8.4"
}

variable "instance_class" {
  type    = string
  default = "db.t4g.micro"
}

variable "username" {
  type = string
}

variable "password" {
  type      = string
  sensitive = true
}

variable "prefix" {
  description = "Parameter path prefix, e.g. /petclinic."
  type        = string
}

variable "db_username" {
  description = "Database user the services log in as."
  type        = string
  default     = "petclinic"
}

variable "db_host" {
  description = "Hostname or IP of the database the services should use."
  type        = string
}

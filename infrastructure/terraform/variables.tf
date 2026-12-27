variable "aws_region" {
  type    = string
  default = "us-east-1"
}
variable "admin_cidr" {
  type        = string
  description = "Administrator IPv4 CIDR, preferably a single /32 address."
  validation {
    condition     = can(cidrhost(var.admin_cidr, 0)) && can(regex("/32$", var.admin_cidr))
    error_message = "Provide an IPv4 /32 for SSH administration."
  }
}
variable "ssh_key_name" {
  type        = string
  description = "Name of an existing EC2 key pair in the selected region."
}
variable "instance_type" {
  type        = string
  description = "x86_64 instance type; verify cost and capacity before applying."
  default     = "t3.medium"
}
variable "root_volume_gib" {
  type    = number
  default = 30
  validation {
    condition     = var.root_volume_gib >= 20
    error_message = "Use at least 20 GiB per node."
  }
}

variable "db_instance_class" {
  type        = string
  description = "RDS PostgreSQL instance class; confirm region and engine availability."
  default     = "db.t4g.medium"
}

variable "db_final_snapshot_identifier" {
  type        = string
  description = "Unique final snapshot identifier for any future intentional database deletion."
  default     = "ventures-production-final"
}

variable "alert_email" {
  type        = string
  description = "Email address for infrastructure alerts; SNS requires subscription confirmation."
}

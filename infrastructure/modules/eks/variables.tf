variable "cluster_name" {
  type = string
}

variable "cluster_version" {
  type = string
}

variable "vpc_id" {
  type = string
}

variable "private_subnets" {
  type = list(string)
}

variable "admin_cidrs" {
  type = list(string)
}

variable "admin_principal_arn" {
  type = string
}
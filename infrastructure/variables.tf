variable "aws_region" {
  description = "AWS region to deploy resources into"
  type        = string
  default     = "eu-north-1"
}

variable "admin_cidrs" {
  description = "Approved administrator CIDRs for EKS API access"
  type        = list(string)
}

variable "admin_principal_arn" {
  description = "IAM role or user ARN for EKS administrator access"
  type        = string
}


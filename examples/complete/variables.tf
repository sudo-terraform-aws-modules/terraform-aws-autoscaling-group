variable "region" {
  type        = string
  default     = "us-east-1"
  description = "AWS region."
}

variable "subnet_ids" {
  type        = list(string)
  description = "Private subnets for the Auto Scaling group across at least two availability zones."
}

variable "security_group_ids" {
  type        = list(string)
  description = "Security group IDs attached to the launched instances."
}

variable "instance_profile_name" {
  type        = string
  description = "IAM instance profile name attached to the launched instances."
}

variable "kms_key_id" {
  type        = string
  description = "KMS key ID used to encrypt the root EBS volume."
}

variable "target_group_arns" {
  type        = list(string)
  default     = []
  description = "ALB or NLB target group ARNs the Auto Scaling group registers instances with."
}

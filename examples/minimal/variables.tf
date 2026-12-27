variable "region" {
  type        = string
  default     = "us-east-1"
  description = "AWS region."
}

variable "subnet_ids" {
  type        = list(string)
  description = "List of subnet IDs the Auto Scaling group places instances into."
}

variable "security_group_ids" {
  type        = list(string)
  default     = []
  description = "List of security group IDs attached to the launched instances."
}

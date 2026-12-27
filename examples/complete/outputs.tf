output "asg_name" {
  description = "Name of the Auto Scaling group."
  value       = module.asg.name
}

output "asg_arn" {
  description = "ARN of the Auto Scaling group."
  value       = module.asg.arn
}

output "launch_template_id" {
  description = "ID of the launch template."
  value       = module.asg.launch_template_id
}

output "scaling_policy_arns" {
  description = "Map of scaling policy name to ARN."
  value       = module.asg.scaling_policy_arns
}

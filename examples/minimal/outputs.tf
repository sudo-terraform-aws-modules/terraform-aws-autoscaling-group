output "asg_name" {
  description = "Name of the Auto Scaling group."
  value       = module.asg.name
}

output "launch_template_id" {
  description = "ID of the launch template."
  value       = module.asg.launch_template_id
}

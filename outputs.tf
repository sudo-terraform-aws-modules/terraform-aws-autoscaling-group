output "id" {
  description = "ID of the Auto Scaling group."
  value       = try(aws_autoscaling_group.this[0].id, null)
}

output "arn" {
  description = "ARN of the Auto Scaling group."
  value       = try(aws_autoscaling_group.this[0].arn, null)
}

output "name" {
  description = "Resolved name of the Auto Scaling group (fixed name or the generated name_prefix result)."
  value       = try(aws_autoscaling_group.this[0].name, null)
}

output "launch_template_id" {
  description = "ID of the launch template used by the Auto Scaling group. Null when the caller supplied launch_template.id and the module did not create one."
  value       = try(aws_launch_template.this[0].id, var.launch_template.id)
}

output "launch_template_arn" {
  description = "ARN of the launch template managed by this module. Null when launch_template.create is false."
  value       = try(aws_launch_template.this[0].arn, null)
}

output "launch_template_latest_version" {
  description = "Latest version of the module-managed launch template. Null when launch_template.create is false."
  value       = try(aws_launch_template.this[0].latest_version, null)
}

output "scaling_policy_arns" {
  description = "Map of scaling policy name to ARN."
  value       = { for k, p in aws_autoscaling_policy.this : k => p.arn }
}

output "lifecycle_hook_names" {
  description = "Set of lifecycle hook names created on the Auto Scaling group."
  value       = toset([for k, _ in aws_autoscaling_lifecycle_hook.this : k])
}

output "schedule_arns" {
  description = "Map of scheduled action name to ARN."
  value       = { for k, s in aws_autoscaling_schedule.this : k => s.arn }
}

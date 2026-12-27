locals {
  create_lt = var.create && var.launch_template.create

  # Use the module-managed launch template when we build it, otherwise fall back to the caller-supplied id.
  effective_lt_id      = local.create_lt ? aws_launch_template.this[0].id : var.launch_template.id
  effective_lt_version = var.launch_template.version

  # Resolve the launch template name_prefix without constructing a null-templated string.
  lt_name_prefix_fallback = var.name == null ? null : "${var.name}-"
  lt_name_prefix = coalesce(
    var.launch_template.name_prefix,
    var.name_prefix,
    local.lt_name_prefix_fallback,
    "asg-",
  )
}

resource "aws_launch_template" "this" {
  count = local.create_lt ? 1 : 0

  name_prefix   = local.lt_name_prefix
  description   = "Managed by terraform-aws-autoscaling-group"
  image_id      = var.launch_template.image_id
  instance_type = var.launch_template.instance_type
  key_name      = var.launch_template.key_name

  vpc_security_group_ids = var.launch_template.security_group_ids
  user_data              = var.launch_template.user_data
  ebs_optimized          = var.launch_template.ebs_optimized

  disable_api_termination              = var.launch_template.disable_api_termination
  disable_api_stop                     = var.launch_template.disable_api_stop
  instance_initiated_shutdown_behavior = "stop"
  update_default_version               = true

  dynamic "iam_instance_profile" {
    for_each = (var.launch_template.iam_instance_profile_name != null || var.launch_template.iam_instance_profile_arn != null) ? [1] : []
    content {
      name = var.launch_template.iam_instance_profile_name
      arn  = var.launch_template.iam_instance_profile_arn
    }
  }

  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 1
    instance_metadata_tags      = "enabled"
  }

  monitoring {
    enabled = var.launch_template.monitoring_enabled
  }

  dynamic "block_device_mappings" {
    for_each = var.launch_template.block_device_mappings
    content {
      device_name  = block_device_mappings.value.device_name
      no_device    = block_device_mappings.value.no_device
      virtual_name = block_device_mappings.value.virtual_name

      dynamic "ebs" {
        for_each = block_device_mappings.value.ebs == null ? [] : [block_device_mappings.value.ebs]
        content {
          delete_on_termination = ebs.value.delete_on_termination
          encrypted             = coalesce(ebs.value.encrypted, true)
          iops                  = ebs.value.iops
          kms_key_id            = ebs.value.kms_key_id
          snapshot_id           = ebs.value.snapshot_id
          throughput            = ebs.value.throughput
          volume_size           = ebs.value.volume_size
          volume_type           = ebs.value.volume_type
        }
      }
    }
  }

  dynamic "network_interfaces" {
    for_each = var.launch_template.network_interfaces
    content {
      associate_public_ip_address = network_interfaces.value.associate_public_ip_address
      delete_on_termination       = network_interfaces.value.delete_on_termination
      description                 = network_interfaces.value.description
      device_index                = network_interfaces.value.device_index
      ipv4_address_count          = network_interfaces.value.ipv4_address_count
      ipv4_addresses              = network_interfaces.value.ipv4_addresses
      ipv6_address_count          = network_interfaces.value.ipv6_address_count
      ipv6_addresses              = network_interfaces.value.ipv6_addresses
      network_interface_id        = network_interfaces.value.network_interface_id
      private_ip_address          = network_interfaces.value.private_ip_address
      security_groups             = network_interfaces.value.security_groups
      subnet_id                   = network_interfaces.value.subnet_id
    }
  }

  dynamic "tag_specifications" {
    for_each = var.launch_template.tag_specifications
    content {
      resource_type = tag_specifications.value.resource_type
      tags          = tag_specifications.value.tags
    }
  }

  tags = var.tags

  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_autoscaling_group" "this" {
  count = var.create ? 1 : 0

  name        = var.name
  name_prefix = var.name == null ? var.name_prefix : null

  vpc_zone_identifier = var.vpc_zone_identifier
  min_size            = var.min_size
  max_size            = var.max_size
  desired_capacity    = var.desired_capacity

  health_check_type         = var.health_check_type
  health_check_grace_period = var.health_check_grace_period
  default_cooldown          = var.default_cooldown
  capacity_rebalance        = var.capacity_rebalance

  wait_for_capacity_timeout = var.wait_for_capacity_timeout
  wait_for_elb_capacity     = var.wait_for_elb_capacity
  protect_from_scale_in     = var.protect_from_scale_in
  termination_policies      = var.termination_policies
  suspended_processes       = var.suspended_processes
  enabled_metrics           = var.enabled_metrics
  metrics_granularity       = var.metrics_granularity
  max_instance_lifetime     = var.max_instance_lifetime
  service_linked_role_arn   = var.service_linked_role_arn

  dynamic "launch_template" {
    for_each = var.mixed_instances_policy == null ? [1] : []
    content {
      id      = local.effective_lt_id
      version = local.effective_lt_version
    }
  }

  dynamic "mixed_instances_policy" {
    for_each = var.mixed_instances_policy == null ? [] : [var.mixed_instances_policy]
    content {
      dynamic "instances_distribution" {
        for_each = mixed_instances_policy.value.instances_distribution == null ? [] : [mixed_instances_policy.value.instances_distribution]
        content {
          on_demand_allocation_strategy            = instances_distribution.value.on_demand_allocation_strategy
          on_demand_base_capacity                  = instances_distribution.value.on_demand_base_capacity
          on_demand_percentage_above_base_capacity = instances_distribution.value.on_demand_percentage_above_base_capacity
          spot_allocation_strategy                 = instances_distribution.value.spot_allocation_strategy
          spot_instance_pools                      = instances_distribution.value.spot_instance_pools
          spot_max_price                           = instances_distribution.value.spot_max_price
        }
      }

      launch_template {
        launch_template_specification {
          launch_template_id = local.effective_lt_id
          version            = local.effective_lt_version
        }

        dynamic "override" {
          for_each = mixed_instances_policy.value.launch_template.override
          content {
            instance_type     = override.value.instance_type
            weighted_capacity = override.value.weighted_capacity

            dynamic "instance_requirements" {
              for_each = override.value.instance_requirements == null ? [] : [override.value.instance_requirements]
              content {
                allowed_instance_types  = instance_requirements.value.allowed_instance_types
                excluded_instance_types = instance_requirements.value.excluded_instance_types
                burstable_performance   = instance_requirements.value.burstable_performance
                bare_metal              = instance_requirements.value.bare_metal
                cpu_manufacturers       = instance_requirements.value.cpu_manufacturers
                instance_generations    = instance_requirements.value.instance_generations
                local_storage           = instance_requirements.value.local_storage
                local_storage_types     = instance_requirements.value.local_storage_types

                memory_mib {
                  min = instance_requirements.value.memory_mib.min
                  max = instance_requirements.value.memory_mib.max
                }
                vcpu_count {
                  min = instance_requirements.value.vcpu_count.min
                  max = instance_requirements.value.vcpu_count.max
                }
              }
            }
          }
        }
      }
    }
  }

  dynamic "instance_refresh" {
    for_each = var.instance_refresh == null ? [] : [var.instance_refresh]
    content {
      strategy = instance_refresh.value.strategy
      triggers = instance_refresh.value.triggers

      dynamic "preferences" {
        for_each = instance_refresh.value.preferences == null ? [] : [instance_refresh.value.preferences]
        content {
          instance_warmup              = preferences.value.instance_warmup
          min_healthy_percentage       = preferences.value.min_healthy_percentage
          max_healthy_percentage       = preferences.value.max_healthy_percentage
          checkpoint_delay             = preferences.value.checkpoint_delay
          checkpoint_percentages       = preferences.value.checkpoint_percentages
          skip_matching                = preferences.value.skip_matching
          auto_rollback                = preferences.value.auto_rollback
          scale_in_protected_instances = preferences.value.scale_in_protected_instances
          standby_instances            = preferences.value.standby_instances
        }
      }
    }
  }

  dynamic "tag" {
    for_each = var.tags
    content {
      key                 = tag.key
      value               = tag.value
      propagate_at_launch = true
    }
  }

  lifecycle {
    create_before_destroy = true

    precondition {
      condition     = (var.name == null) != (var.name_prefix == null)
      error_message = "Set exactly one of name or name_prefix (not both, not neither). Prefer name_prefix because create_before_destroy is enabled."
    }

    precondition {
      condition     = var.max_size >= var.min_size
      error_message = "Set max_size greater than or equal to min_size."
    }

    precondition {
      condition     = var.desired_capacity == null ? true : (var.desired_capacity >= var.min_size && var.desired_capacity <= var.max_size)
      error_message = "Set desired_capacity between min_size and max_size, or leave it null."
    }
  }
}

resource "aws_autoscaling_policy" "this" {
  for_each = var.create ? var.scaling_policies : {}

  name                   = each.key
  autoscaling_group_name = aws_autoscaling_group.this[0].name

  policy_type               = each.value.policy_type
  adjustment_type           = each.value.adjustment_type
  scaling_adjustment        = each.value.scaling_adjustment
  cooldown                  = each.value.cooldown
  min_adjustment_magnitude  = each.value.min_adjustment_magnitude
  estimated_instance_warmup = each.value.estimated_instance_warmup

  dynamic "target_tracking_configuration" {
    for_each = each.value.target_tracking_configuration == null ? [] : [each.value.target_tracking_configuration]
    content {
      target_value     = target_tracking_configuration.value.target_value
      disable_scale_in = target_tracking_configuration.value.disable_scale_in

      dynamic "predefined_metric_specification" {
        for_each = target_tracking_configuration.value.predefined_metric_specification == null ? [] : [target_tracking_configuration.value.predefined_metric_specification]
        content {
          predefined_metric_type = predefined_metric_specification.value.predefined_metric_type
          resource_label         = predefined_metric_specification.value.resource_label
        }
      }

      dynamic "customized_metric_specification" {
        for_each = target_tracking_configuration.value.customized_metric_specification == null ? [] : [target_tracking_configuration.value.customized_metric_specification]
        content {
          metric_name = customized_metric_specification.value.metric_name
          namespace   = customized_metric_specification.value.namespace
          statistic   = customized_metric_specification.value.statistic
          unit        = customized_metric_specification.value.unit

          dynamic "metric_dimension" {
            for_each = customized_metric_specification.value.metric_dimension
            content {
              name  = metric_dimension.value.name
              value = metric_dimension.value.value
            }
          }
        }
      }
    }
  }

  dynamic "step_adjustment" {
    for_each = each.value.step_adjustment
    content {
      scaling_adjustment          = step_adjustment.value.scaling_adjustment
      metric_interval_lower_bound = step_adjustment.value.metric_interval_lower_bound
      metric_interval_upper_bound = step_adjustment.value.metric_interval_upper_bound
    }
  }

  dynamic "predictive_scaling_configuration" {
    for_each = each.value.predictive_scaling_configuration == null ? [] : [each.value.predictive_scaling_configuration]
    content {
      max_capacity_breach_behavior = predictive_scaling_configuration.value.max_capacity_breach_behavior
      max_capacity_buffer          = predictive_scaling_configuration.value.max_capacity_buffer
      mode                         = predictive_scaling_configuration.value.mode
      scheduling_buffer_time       = predictive_scaling_configuration.value.scheduling_buffer_time

      metric_specification {
        target_value = predictive_scaling_configuration.value.metric_specification.target_value

        dynamic "predefined_load_metric_specification" {
          for_each = predictive_scaling_configuration.value.metric_specification.predefined_load_metric_specification == null ? [] : [predictive_scaling_configuration.value.metric_specification.predefined_load_metric_specification]
          content {
            predefined_metric_type = predefined_load_metric_specification.value.predefined_metric_type
            resource_label         = predefined_load_metric_specification.value.resource_label
          }
        }

        dynamic "predefined_metric_pair_specification" {
          for_each = predictive_scaling_configuration.value.metric_specification.predefined_metric_pair_specification == null ? [] : [predictive_scaling_configuration.value.metric_specification.predefined_metric_pair_specification]
          content {
            predefined_metric_type = predefined_metric_pair_specification.value.predefined_metric_type
            resource_label         = predefined_metric_pair_specification.value.resource_label
          }
        }

        dynamic "predefined_scaling_metric_specification" {
          for_each = predictive_scaling_configuration.value.metric_specification.predefined_scaling_metric_specification == null ? [] : [predictive_scaling_configuration.value.metric_specification.predefined_scaling_metric_specification]
          content {
            predefined_metric_type = predefined_scaling_metric_specification.value.predefined_metric_type
            resource_label         = predefined_scaling_metric_specification.value.resource_label
          }
        }
      }
    }
  }
}

resource "aws_autoscaling_lifecycle_hook" "this" {
  for_each = var.create ? var.lifecycle_hooks : {}

  name                    = each.key
  autoscaling_group_name  = aws_autoscaling_group.this[0].name
  lifecycle_transition    = each.value.lifecycle_transition
  default_result          = each.value.default_result
  heartbeat_timeout       = each.value.heartbeat_timeout
  notification_metadata   = each.value.notification_metadata
  notification_target_arn = each.value.notification_target_arn
  role_arn                = each.value.role_arn
}

resource "aws_autoscaling_schedule" "this" {
  for_each = var.create ? var.schedules : {}

  scheduled_action_name  = each.key
  autoscaling_group_name = aws_autoscaling_group.this[0].name

  min_size         = each.value.min_size
  max_size         = each.value.max_size
  desired_capacity = each.value.desired_capacity
  start_time       = each.value.start_time
  end_time         = each.value.end_time
  recurrence       = each.value.recurrence
  time_zone        = each.value.time_zone
}

resource "aws_autoscaling_attachment" "this" {
  for_each = var.create ? toset(var.target_group_arns) : toset([])

  autoscaling_group_name = aws_autoscaling_group.this[0].name
  lb_target_group_arn    = each.value
}

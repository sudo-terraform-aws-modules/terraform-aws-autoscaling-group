variable "create" {
  type        = bool
  default     = true
  description = "Create the Auto Scaling group and its launch template. Set to false to suppress all resources while keeping variables addressable."
}

variable "name" {
  type        = string
  default     = null
  description = "Fixed name for the Auto Scaling group. Mutually exclusive with name_prefix. Setting a fixed name blocks lifecycle create_before_destroy replacements, so prefer name_prefix unless you have a strong reason."
}

variable "name_prefix" {
  type        = string
  default     = null
  description = "Prefix used to generate a unique Auto Scaling group name. Required when name is not set. Preferred over name because create_before_destroy is enabled on the ASG and launch template, which collides on a fixed name."
}

variable "vpc_zone_identifier" {
  type        = list(string)
  nullable    = false
  description = "List of subnet IDs the Auto Scaling group places instances into. At least one subnet is required."

  validation {
    condition     = length(var.vpc_zone_identifier) > 0
    error_message = "Set vpc_zone_identifier to a non-empty list of subnet IDs."
  }
}

variable "min_size" {
  type        = number
  default     = 1
  description = "Minimum number of instances the Auto Scaling group keeps running. Must be greater than or equal to 0."

  validation {
    condition     = var.min_size >= 0
    error_message = "Set min_size to 0 or a positive integer."
  }
}

variable "max_size" {
  type        = number
  default     = 1
  description = "Maximum number of instances the Auto Scaling group can run. Must be greater than or equal to min_size."

  validation {
    condition     = var.max_size >= 0
    error_message = "Set max_size to 0 or a positive integer."
  }
}

variable "desired_capacity" {
  type        = number
  default     = null
  description = "Desired number of instances. Leave null to let the Auto Scaling group decide, or set between min_size and max_size."
}

variable "health_check_type" {
  type        = string
  default     = "EC2"
  description = "Health check type. Must be EC2 (instance status checks) or ELB (target group health checks). Use ELB when the ASG is attached to a load balancer target group."

  validation {
    condition     = contains(["EC2", "ELB"], var.health_check_type)
    error_message = "Set health_check_type to EC2 or ELB."
  }
}

variable "health_check_grace_period" {
  type        = number
  default     = 300
  description = "Seconds after instance launch before Auto Scaling checks the health status. Set this long enough for bootstrapping and warm-up."

  validation {
    condition     = var.health_check_grace_period >= 0
    error_message = "Set health_check_grace_period to 0 or a positive integer."
  }
}

variable "default_cooldown" {
  type        = number
  default     = 300
  description = "Seconds after a scaling activity before another activity can start. Reduces oscillation under rapidly changing load."
}

variable "capacity_rebalance" {
  type        = bool
  default     = null
  description = "Enable capacity rebalancing when using mixed_instances_policy with Spot. Null leaves the AWS default in place. Recommended true for Spot-heavy fleets."
}

variable "wait_for_capacity_timeout" {
  type        = string
  default     = "10m"
  description = "Duration Terraform waits for ASG capacity before timing out. Set to '0' to skip waiting (not recommended in production)."
}

variable "wait_for_elb_capacity" {
  type        = number
  default     = null
  description = "Number of instances that must report healthy in the attached target groups before Terraform returns. Null disables the check."
}

variable "protect_from_scale_in" {
  type        = bool
  default     = false
  description = "Protect instances in the group from being terminated by scale-in events. Use for workloads that must drain gracefully via lifecycle hooks."
}

variable "termination_policies" {
  type        = list(string)
  default     = ["Default"]
  description = "Ordered list of termination policies. Valid values include Default, OldestInstance, NewestInstance, OldestLaunchConfiguration, OldestLaunchTemplate, ClosestToNextInstanceHour, AllocationStrategy."
}

variable "suspended_processes" {
  type        = list(string)
  default     = []
  description = "List of Auto Scaling processes to suspend. Useful when freezing scaling activities during deploys or incidents."
}

variable "enabled_metrics" {
  type        = set(string)
  default     = []
  description = "Set of CloudWatch metrics to enable for the Auto Scaling group. Empty set leaves metrics off."
}

variable "metrics_granularity" {
  type        = string
  default     = "1Minute"
  description = "Granularity of enabled CloudWatch metrics. Only '1Minute' is currently supported by AWS."

  validation {
    condition     = var.metrics_granularity == "1Minute"
    error_message = "Set metrics_granularity to 1Minute (the only value AWS supports)."
  }
}

variable "max_instance_lifetime" {
  type        = number
  default     = null
  description = "Maximum lifetime of ASG instances in seconds. When set, instances are replaced after this duration. Must be between 86400 (1 day) and 31536000 (1 year). Null disables the feature."

  validation {
    condition     = var.max_instance_lifetime == null || (var.max_instance_lifetime >= 86400 && var.max_instance_lifetime <= 31536000)
    error_message = "Set max_instance_lifetime to null or a value between 86400 (1 day) and 31536000 (1 year) seconds."
  }
}

variable "service_linked_role_arn" {
  type        = string
  default     = null
  description = "ARN of the IAM service-linked role for Auto Scaling. Null uses the default AWSServiceRoleForAutoScaling role in the account."
}

variable "instance_refresh" {
  type = object({
    strategy = string
    triggers = optional(list(string), [])
    preferences = optional(object({
      instance_warmup              = optional(string)
      min_healthy_percentage       = optional(number, 90)
      max_healthy_percentage       = optional(number)
      checkpoint_delay             = optional(string)
      checkpoint_percentages       = optional(list(number))
      skip_matching                = optional(bool)
      auto_rollback                = optional(bool)
      scale_in_protected_instances = optional(string)
      standby_instances            = optional(string)
    }))
  })
  default     = null
  description = "Instance refresh configuration. strategy must be 'Rolling'. Use triggers to refresh on arbitrary tag changes. Set auto_rollback = true for safer production rollouts."

  validation {
    condition     = var.instance_refresh == null ? true : contains(["Rolling"], var.instance_refresh.strategy)
    error_message = "Set instance_refresh.strategy to Rolling (the only strategy AWS supports)."
  }
}

variable "target_group_arns" {
  type        = list(string)
  default     = []
  description = "List of target group ARNs the Auto Scaling group attaches instances to. An aws_autoscaling_attachment is created per ARN."
}

variable "launch_template" {
  type = object({
    create                    = optional(bool, true)
    id                        = optional(string)
    name_prefix               = optional(string)
    image_id                  = optional(string)
    instance_type             = optional(string)
    key_name                  = optional(string)
    security_group_ids        = optional(list(string), [])
    iam_instance_profile_name = optional(string)
    iam_instance_profile_arn  = optional(string)
    user_data                 = optional(string)
    ebs_optimized             = optional(bool, true)
    disable_api_termination   = optional(bool)
    disable_api_stop          = optional(bool)
    monitoring_enabled        = optional(bool, true)
    version                   = optional(string, "$Latest")

    block_device_mappings = optional(list(object({
      device_name  = string
      no_device    = optional(string)
      virtual_name = optional(string)
      ebs = optional(object({
        delete_on_termination = optional(bool, true)
        encrypted             = optional(bool, true)
        iops                  = optional(number)
        kms_key_id            = optional(string)
        snapshot_id           = optional(string)
        throughput            = optional(number)
        volume_size           = optional(number)
        volume_type           = optional(string, "gp3")
      }))
    })), [])

    network_interfaces = optional(list(object({
      associate_public_ip_address = optional(bool)
      delete_on_termination       = optional(bool)
      description                 = optional(string)
      device_index                = optional(number)
      ipv4_address_count          = optional(number)
      ipv4_addresses              = optional(list(string))
      ipv6_address_count          = optional(number)
      ipv6_addresses              = optional(list(string))
      network_interface_id        = optional(string)
      private_ip_address          = optional(string)
      security_groups             = optional(list(string))
      subnet_id                   = optional(string)
    })), [])

    tag_specifications = optional(list(object({
      resource_type = string
      tags          = map(string)
    })), [])
  })
  default = {
    create = true
  }
  description = "Launch template configuration. Set create = true to build a new launch template from the fields below; set create = false and pass an id to reuse an existing one. When create = true, image_id and instance_type are required. IMDSv2, EBS encryption, EBS-optimized and detailed monitoring are enforced as secure defaults."

  validation {
    condition     = var.launch_template.create ? (var.launch_template.image_id != null && var.launch_template.instance_type != null) : (var.launch_template.id != null)
    error_message = "When launch_template.create is true, set launch_template.image_id and launch_template.instance_type. When launch_template.create is false, set launch_template.id to an existing launch template ID."
  }

  validation {
    condition = alltrue([
      for m in var.launch_template.block_device_mappings :
      m.ebs == null ? true : m.ebs.encrypted != false
    ])
    error_message = "Set every block_device_mappings[*].ebs.encrypted to true (or leave it unset to inherit the secure default). Plaintext EBS volumes are not allowed."
  }
}

variable "mixed_instances_policy" {
  type = object({
    instances_distribution = optional(object({
      on_demand_allocation_strategy            = optional(string)
      on_demand_base_capacity                  = optional(number)
      on_demand_percentage_above_base_capacity = optional(number)
      spot_allocation_strategy                 = optional(string)
      spot_instance_pools                      = optional(number)
      spot_max_price                           = optional(string)
    }))
    launch_template = object({
      override = optional(list(object({
        instance_type     = optional(string)
        weighted_capacity = optional(string)
        instance_requirements = optional(object({
          allowed_instance_types  = optional(list(string))
          excluded_instance_types = optional(list(string))
          burstable_performance   = optional(string)
          bare_metal              = optional(string)
          cpu_manufacturers       = optional(list(string))
          instance_generations    = optional(list(string))
          local_storage           = optional(string)
          local_storage_types     = optional(list(string))
          memory_mib = object({
            min = number
            max = optional(number)
          })
          vcpu_count = object({
            min = number
            max = optional(number)
          })
        }))
      })), [])
    })
  })
  default     = null
  description = "Mixed instances policy for using multiple instance types and Spot/On-Demand in one Auto Scaling group. Leave null to use a single instance type from the launch template. See AWS docs for allocation strategy semantics."
}

variable "scaling_policies" {
  type = map(object({
    policy_type               = optional(string, "TargetTrackingScaling")
    adjustment_type           = optional(string)
    scaling_adjustment        = optional(number)
    cooldown                  = optional(number)
    min_adjustment_magnitude  = optional(number)
    estimated_instance_warmup = optional(number)

    target_tracking_configuration = optional(object({
      target_value     = number
      disable_scale_in = optional(bool)
      predefined_metric_specification = optional(object({
        predefined_metric_type = string
        resource_label         = optional(string)
      }))
      customized_metric_specification = optional(object({
        metric_name = optional(string)
        namespace   = optional(string)
        statistic   = optional(string)
        unit        = optional(string)
        metric_dimension = optional(list(object({
          name  = string
          value = string
        })), [])
      }))
    }))

    step_adjustment = optional(list(object({
      scaling_adjustment          = number
      metric_interval_lower_bound = optional(string)
      metric_interval_upper_bound = optional(string)
    })), [])

    predictive_scaling_configuration = optional(object({
      max_capacity_breach_behavior = optional(string)
      max_capacity_buffer          = optional(number)
      mode                         = optional(string)
      scheduling_buffer_time       = optional(number)
      metric_specification = object({
        target_value = number
        predefined_load_metric_specification = optional(object({
          predefined_metric_type = string
          resource_label         = optional(string)
        }))
        predefined_metric_pair_specification = optional(object({
          predefined_metric_type = string
          resource_label         = optional(string)
        }))
        predefined_scaling_metric_specification = optional(object({
          predefined_metric_type = string
          resource_label         = optional(string)
        }))
      })
    }))
  }))
  default     = {}
  description = "Map of Auto Scaling policies keyed by policy name. policy_type must be one of SimpleScaling, StepScaling, TargetTrackingScaling or PredictiveScaling. See AWS docs for which fields apply per policy_type."

  validation {
    condition = alltrue([
      for k, p in var.scaling_policies :
      contains(["SimpleScaling", "StepScaling", "TargetTrackingScaling", "PredictiveScaling"], p.policy_type)
    ])
    error_message = "Set every scaling_policies[*].policy_type to one of SimpleScaling, StepScaling, TargetTrackingScaling or PredictiveScaling."
  }
}

variable "lifecycle_hooks" {
  type = map(object({
    lifecycle_transition    = string
    default_result          = optional(string, "ABANDON")
    heartbeat_timeout       = optional(number, 3600)
    notification_metadata   = optional(string)
    notification_target_arn = optional(string)
    role_arn                = optional(string)
  }))
  default     = {}
  description = "Map of Auto Scaling lifecycle hooks keyed by hook name. Use to drain, warm up or snapshot instances during launch or termination."

  validation {
    condition = alltrue([
      for k, h in var.lifecycle_hooks :
      contains(["autoscaling:EC2_INSTANCE_LAUNCHING", "autoscaling:EC2_INSTANCE_TERMINATING"], h.lifecycle_transition)
    ])
    error_message = "Set every lifecycle_hooks[*].lifecycle_transition to autoscaling:EC2_INSTANCE_LAUNCHING or autoscaling:EC2_INSTANCE_TERMINATING."
  }

  validation {
    condition = alltrue([
      for k, h in var.lifecycle_hooks :
      contains(["CONTINUE", "ABANDON"], h.default_result)
    ])
    error_message = "Set every lifecycle_hooks[*].default_result to CONTINUE or ABANDON."
  }
}

variable "schedules" {
  type = map(object({
    min_size         = optional(number)
    max_size         = optional(number)
    desired_capacity = optional(number)
    start_time       = optional(string)
    end_time         = optional(string)
    recurrence       = optional(string)
    time_zone        = optional(string)
  }))
  default     = {}
  description = "Map of Auto Scaling scheduled actions keyed by action name. recurrence uses cron syntax. Supply either a recurrence or a start_time (plus optional end_time) for one-off actions."
}

variable "tags" {
  type        = map(string)
  default     = {}
  description = "Map of tags applied to the Auto Scaling group and propagated to launched instances. Merge in cost allocation and ownership tags via your tagging strategy."
}

provider "aws" {
  region = var.region
}

data "aws_ami" "al2023" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-*-x86_64"]
  }
}

module "asg" {
  source = "../.."

  name_prefix         = "complete-"
  vpc_zone_identifier = var.subnet_ids

  min_size         = 2
  max_size         = 10
  desired_capacity = 2

  health_check_type         = "ELB"
  health_check_grace_period = 300
  capacity_rebalance        = true
  protect_from_scale_in     = false

  max_instance_lifetime = 604800 # 7 days

  target_group_arns = var.target_group_arns

  launch_template = {
    create                    = true
    image_id                  = data.aws_ami.al2023.id
    instance_type             = "t3.medium"
    security_group_ids        = var.security_group_ids
    iam_instance_profile_name = var.instance_profile_name
    user_data                 = base64encode("#!/bin/bash\necho hello\n")

    block_device_mappings = [
      {
        device_name = "/dev/xvda"
        ebs = {
          volume_size = 30
          volume_type = "gp3"
          encrypted   = true
          kms_key_id  = var.kms_key_id
        }
      }
    ]

    tag_specifications = [
      {
        resource_type = "instance"
        tags = {
          Role = "worker"
        }
      }
    ]
  }

  mixed_instances_policy = {
    instances_distribution = {
      on_demand_base_capacity                  = 1
      on_demand_percentage_above_base_capacity = 25
      spot_allocation_strategy                 = "capacity-optimized"
    }
    launch_template = {
      override = [
        { instance_type = "t3.medium" },
        { instance_type = "t3a.medium" },
        { instance_type = "m6i.large" },
      ]
    }
  }

  scaling_policies = {
    cpu-target = {
      policy_type               = "TargetTrackingScaling"
      estimated_instance_warmup = 120
      target_tracking_configuration = {
        target_value = 60
        predefined_metric_specification = {
          predefined_metric_type = "ASGAverageCPUUtilization"
        }
      }
    }

    scale-out-step = {
      policy_type               = "StepScaling"
      adjustment_type           = "ChangeInCapacity"
      estimated_instance_warmup = 60
      step_adjustment = [
        {
          scaling_adjustment          = 1
          metric_interval_lower_bound = "0"
          metric_interval_upper_bound = "20"
        },
        {
          scaling_adjustment          = 2
          metric_interval_lower_bound = "20"
        }
      ]
    }
  }

  lifecycle_hooks = {
    drain-connections = {
      lifecycle_transition = "autoscaling:EC2_INSTANCE_TERMINATING"
      default_result       = "CONTINUE"
      heartbeat_timeout    = 300
    }

    warm-up = {
      lifecycle_transition = "autoscaling:EC2_INSTANCE_LAUNCHING"
      default_result       = "CONTINUE"
      heartbeat_timeout    = 180
    }
  }

  schedules = {
    scale-down-nights = {
      min_size         = 1
      max_size         = 2
      desired_capacity = 1
      recurrence       = "0 20 * * *"
      time_zone        = "Etc/UTC"
    }
  }

  instance_refresh = {
    strategy = "Rolling"
    preferences = {
      min_healthy_percentage = 90
      auto_rollback          = true
    }
  }

  tags = {
    Environment = "example"
    Owner       = "platform"
  }
}

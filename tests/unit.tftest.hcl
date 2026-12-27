mock_provider "aws" {}

variables {
  name_prefix         = "test-asg-"
  vpc_zone_identifier = ["subnet-00000001"]

  launch_template = {
    create        = true
    image_id      = "ami-00000001"
    instance_type = "t3.micro"
  }
}

run "defaults_build_asg_and_lt" {
  command = plan

  assert {
    condition     = length(aws_launch_template.this) == 1
    error_message = "Expected a single launch template when launch_template.create is true."
  }

  assert {
    condition     = length(aws_autoscaling_group.this) == 1
    error_message = "Expected a single Auto Scaling group when create is true."
  }

  assert {
    condition     = aws_launch_template.this[0].metadata_options[0].http_tokens == "required"
    error_message = "IMDSv2 must be required in the launch template metadata_options."
  }

  assert {
    condition     = tostring(aws_launch_template.this[0].ebs_optimized) == "true"
    error_message = "EBS-optimized must default to true."
  }

  assert {
    condition     = tostring(aws_launch_template.this[0].monitoring[0].enabled) == "true"
    error_message = "Detailed monitoring must default to enabled."
  }

  assert {
    condition     = aws_autoscaling_group.this[0].health_check_type == "EC2"
    error_message = "Default health_check_type should be EC2."
  }
}

run "rejects_unencrypted_ebs" {
  command = plan

  variables {
    launch_template = {
      create        = true
      image_id      = "ami-00000001"
      instance_type = "t3.micro"
      block_device_mappings = [
        {
          device_name = "/dev/xvda"
          ebs = {
            volume_size = 20
            encrypted   = false
          }
        }
      ]
    }
  }

  expect_failures = [var.launch_template]
}

run "rejects_both_name_and_name_prefix" {
  command = plan

  variables {
    name        = "test-asg"
    name_prefix = "test-asg-"
  }

  expect_failures = [aws_autoscaling_group.this]
}

run "rejects_neither_name_nor_name_prefix" {
  command = plan

  variables {
    name        = null
    name_prefix = null
  }

  expect_failures = [aws_autoscaling_group.this]
}

run "rejects_lt_create_without_image_id" {
  command = plan

  variables {
    launch_template = {
      create        = true
      instance_type = "t3.micro"
    }
  }

  expect_failures = [var.launch_template]
}

run "rejects_bad_health_check_type" {
  command = plan

  variables {
    health_check_type = "LB"
  }

  expect_failures = [var.health_check_type]
}

run "rejects_bad_scaling_policy_type" {
  command = plan

  variables {
    scaling_policies = {
      cpu = {
        policy_type = "SmoothScaling"
      }
    }
  }

  expect_failures = [var.scaling_policies]
}

run "rejects_bad_lifecycle_transition" {
  command = plan

  variables {
    lifecycle_hooks = {
      drain = {
        lifecycle_transition = "autoscaling:EC2_INSTANCE_RESTING"
      }
    }
  }

  expect_failures = [var.lifecycle_hooks]
}

run "rejects_max_lt_min" {
  command = plan

  variables {
    min_size = 5
    max_size = 3
  }

  expect_failures = [aws_autoscaling_group.this]
}

run "uses_existing_lt_when_create_false" {
  command = plan

  variables {
    launch_template = {
      create = false
      id     = "lt-00000001"
    }
  }

  assert {
    condition     = length(aws_launch_template.this) == 0
    error_message = "Expected no launch template to be created when launch_template.create is false."
  }

  assert {
    condition     = length(aws_autoscaling_group.this) == 1
    error_message = "Auto Scaling group should still be created."
  }
}

run "create_false_no_resources" {
  command = plan

  variables {
    create = false
  }

  assert {
    condition     = length(aws_autoscaling_group.this) == 0
    error_message = "Expected no Auto Scaling group when create is false."
  }

  assert {
    condition     = length(aws_launch_template.this) == 0
    error_message = "Expected no launch template when create is false."
  }
}

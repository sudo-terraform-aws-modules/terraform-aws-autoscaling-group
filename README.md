<!-- prettier-ignore-start -->
# terraform-aws-autoscaling-group

| [![Terraform CI](https://github.com/sudo-terraform-aws-modules/terraform-aws-autoscaling-group/actions/workflows/main.yml/badge.svg)](https://github.com/sudo-terraform-aws-modules/terraform-aws-autoscaling-group/actions/workflows/main.yml) | [![Terraform](https://img.shields.io/badge/terraform-%3E%3D1.6-7B42BC?logo=terraform)](versions.tf) | [![AWS provider](https://img.shields.io/badge/aws%20provider-%3E%3D6.0-FF9900)](versions.tf) | [![License](https://img.shields.io/github/license/sudo-terraform-aws-modules/terraform-aws-autoscaling-group)](LICENSE) |
| --- | --- | --- | --- |

<img width="600" alt="SUDO x AWS" src="https://github.com/user-attachments/assets/f7044ff9-afce-4811-91c6-2f3c95635abb" />

Terraform module that creates an Amazon EC2 Auto Scaling group with an optional launch template, scaling policies, lifecycle hooks, scheduled actions, and target group attachments.

The defaults enforce IMDSv2 required, EBS encryption on every mapped volume, EBS-optimized instances, detailed monitoring enabled, and `create_before_destroy` on both the ASG and the launch template so that replacements do not take the fleet below the desired capacity.

## Usage

```hcl
module "asg" {
  source  = "sudo-terraform-aws-modules/autoscaling-group/aws"
  version = "1.0.0"

  name_prefix         = "api-"
  vpc_zone_identifier = ["subnet-aaa", "subnet-bbb"]

  min_size         = 2
  max_size         = 10
  desired_capacity = 2

  launch_template = {
    create             = true
    image_id           = "ami-0123456789abcdef0"
    instance_type      = "t3.medium"
    security_group_ids = ["sg-0123456789abcdef0"]
  }

  tags = {
    Environment = "production"
  }
}
```

See [examples/minimal](examples/minimal) and [examples/complete](examples/complete).

## Things to know before you apply

**Use `name_prefix`, not `name`.** The module sets `create_before_destroy = true` on both the Auto Scaling group and the launch template. A fixed `name` collides with itself during replacement; `name_prefix` lets Terraform roll out a new resource before deleting the old one.

**Secure defaults are enforced, not optional.** `metadata_options.http_tokens` is hardcoded to `required` (IMDSv2), EBS volumes must have `encrypted = true` (variable validation rejects any mapping with `encrypted = false`), and `ebs_optimized` defaults to `true`. If you need to deviate, do it in a fork, not in a caller flag.

**Costs.** Mixed instance policies, instance refresh, and lifecycle hooks are off by default. Enable them only when you need them.

**State secrets.** User data may contain bootstrap secrets. Treat your Terraform state as sensitive.

**IAM you need.** The caller principal needs `autoscaling:*`, `ec2:*LaunchTemplate*`, `ec2:RunInstances`, `iam:PassRole` for the instance profile, and `kms:*` on any CMK you reference.

<!-- prettier-ignore-end -->

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
| ---- | ------- |
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.6 |
| <a name="requirement_aws"></a> [aws](#requirement\_aws) | >= 6.0 |

## Providers

| Name | Version |
| ---- | ------- |
| <a name="provider_aws"></a> [aws](#provider\_aws) | >= 6.0 |

## Modules

No modules.

## Resources

| Name | Type |
| ---- | ---- |
| [aws_autoscaling_attachment.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/autoscaling_attachment) | resource |
| [aws_autoscaling_group.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/autoscaling_group) | resource |
| [aws_autoscaling_lifecycle_hook.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/autoscaling_lifecycle_hook) | resource |
| [aws_autoscaling_policy.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/autoscaling_policy) | resource |
| [aws_autoscaling_schedule.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/autoscaling_schedule) | resource |
| [aws_launch_template.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/launch_template) | resource |

## Inputs

See [variables.tf](variables.tf) for complete descriptions of every input.

## Outputs

See [outputs.tf](outputs.tf) for complete descriptions of every output.
<!-- END_TF_DOCS -->

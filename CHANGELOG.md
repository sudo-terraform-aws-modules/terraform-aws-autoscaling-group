# Changelog

All notable changes to this module are documented here. The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and the module uses [Semantic Versioning](https://semver.org/).

## [Unreleased]

## [1.0.0] - 2026-12-27

### Added

- Initial release of `terraform-aws-autoscaling-group`.
- `aws_autoscaling_group` with `name_prefix` and `create_before_destroy` for safe replacements, typed inputs, and preconditions on name, capacity, and desired/min/max relationships.
- Optional in-module `aws_launch_template` with secure defaults hardcoded: IMDSv2 required (`http_tokens = required`, hop limit 1), instance metadata tags enabled, EBS-optimized on by default, and EBS encryption enforced via variable validation.
- Support for bring-your-own launch template via `launch_template.create = false` + `launch_template.id`.
- `mixed_instances_policy` for Spot + On-Demand fleets with instance requirements, overrides, and instances distribution.
- `aws_autoscaling_policy` map keyed by policy name with validated `policy_type` (SimpleScaling, StepScaling, TargetTrackingScaling, PredictiveScaling) and full target-tracking, step-scaling, and predictive-scaling blocks.
- `aws_autoscaling_lifecycle_hook` map with validated `lifecycle_transition` and `default_result`.
- `aws_autoscaling_schedule` map for scheduled scaling actions (cron recurrence or one-off window).
- `aws_autoscaling_attachment` per target group ARN for load-balancer integration.
- Instance refresh with Rolling strategy and preferences (min/max healthy percentage, auto-rollback, checkpoints).
- `terraform test` unit tests covering secure defaults, name/name_prefix precondition, EBS encryption enforcement, enum validations, create=false, and bring-your-own launch template.
- Minimal and complete usage examples.

[1.0.0]: https://github.com/sudo-terraform-aws-modules/terraform-aws-autoscaling-group/releases/tag/v1.0.0

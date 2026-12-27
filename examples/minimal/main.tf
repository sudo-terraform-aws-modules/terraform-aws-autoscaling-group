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

  name_prefix         = "example-"
  vpc_zone_identifier = var.subnet_ids

  min_size         = 1
  max_size         = 2
  desired_capacity = 1

  launch_template = {
    create             = true
    image_id           = data.aws_ami.al2023.id
    instance_type      = "t3.micro"
    security_group_ids = var.security_group_ids
  }

  tags = {
    Environment = "example"
  }
}

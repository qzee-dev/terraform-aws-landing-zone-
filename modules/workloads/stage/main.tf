data "aws_availability_zones" "available" {
  state = "available"

  lifecycle {
    postcondition {
      condition     = length(self.names) >= 3
      error_message = "The selected AWS region must have at least three available Availability Zones."
    }
  }
}

resource "aws_vpc" "stage" {
  cidr_block           = "10.60.0.0/16"
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = {
    Name        = "stage-vpc"
    Environment = "Stage"
    Compliance  = "HIPAA"
    Automation  = "Terraform"
  }
}

resource "aws_default_security_group" "stage" {
  vpc_id = aws_vpc.stage.id

  ingress = []
  egress  = []

  tags = {
    Name        = "stage-default-sg"
    Environment = "Stage"
  }
}

resource "aws_subnet" "app" {
  count                   = 3
  vpc_id                  = aws_vpc.stage.id
  cidr_block              = cidrsubnet(aws_vpc.stage.cidr_block, 8, count.index + 10)
  availability_zone       = data.aws_availability_zones.available.names[count.index]
  map_public_ip_on_launch = false

  tags = {
    Name = "stage-app-subnet-${count.index + 1}"
  }
}

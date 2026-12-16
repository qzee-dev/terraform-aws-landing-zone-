data "aws_availability_zones" "available" {
  state = "available"

  lifecycle {
    postcondition {
      condition     = length(self.names) >= 3
      error_message = "The selected AWS region must have at least three available Availability Zones."
    }
  }
}

resource "aws_vpc" "prod" {
  cidr_block           = "10.50.0.0/16"
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = {
    Name        = "prod-vpc"
    Environment = "Prod"
    Compliance  = "HIPAA"
    Automation  = "Terraform"
  }
}

resource "aws_default_security_group" "prod" {
  vpc_id = aws_vpc.prod.id

  ingress = []
  egress  = []

  tags = {
    Name        = "prod-default-sg"
    Environment = "Prod"
  }
}

resource "aws_subnet" "app" {
  count                   = 3
  vpc_id                  = aws_vpc.prod.id
  cidr_block              = cidrsubnet(aws_vpc.prod.cidr_block, 8, count.index + 10)
  availability_zone       = data.aws_availability_zones.available.names[count.index]
  map_public_ip_on_launch = false

  tags = {
    Name = "prod-app-subnet-${count.index + 1}"
  }
}

resource "aws_subnet" "db" {
  count                   = 3
  vpc_id                  = aws_vpc.prod.id
  cidr_block              = cidrsubnet(aws_vpc.prod.cidr_block, 8, count.index + 20)
  availability_zone       = data.aws_availability_zones.available.names[count.index]
  map_public_ip_on_launch = false

  tags = {
    Name = "prod-db-subnet-${count.index + 1}"
  }
}

resource "aws_db_subnet_group" "db" {
  name       = "prod-db-subnet-group"
  subnet_ids = aws_subnet.db[*].id
}

resource "aws_security_group" "db" {
  name        = "prod-db-sg"
  description = "Restricted DB security group"
  vpc_id      = aws_vpc.prod.id

  ingress {
    description = "PostgreSQL from private application networks"
    from_port   = 5432
    to_port     = 5432
    protocol    = "tcp"
    cidr_blocks = ["10.50.0.0/16"]
  }

  egress {
    description = "No broad egress is permitted"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["10.50.0.0/16"]
  }
}

resource "aws_cloudwatch_log_group" "postgres" {
  name              = "/aws/rds/prod-db-primary/postgresql"
  retention_in_days = 30
  kms_key_id        = aws_kms_key.prod_rds.arn
}

resource "aws_kms_key" "prod_rds" {
  description             = "Production RDS and CloudWatch KMS key"
  enable_key_rotation     = true
  deletion_window_in_days = 30
}

resource "aws_db_parameter_group" "postgres" {
  name   = "prod-postgres16"
  family = "postgres16"

  parameter {
    name  = "log_connections"
    value = "1"
  }

  parameter {
    name  = "log_disconnections"
    value = "1"
  }
}

resource "aws_db_instance" "primary" {
  identifier                          = "prod-db-primary"
  allocated_storage                   = 100
  max_allocated_storage               = 500
  db_name                             = "appdb"
  username                            = "dbadmin"
  password                            = var.db_password
  engine                              = "postgres"
  engine_version                      = "16"
  instance_class                      = "db.t3.medium"
  db_subnet_group_name                = aws_db_subnet_group.db.name
  vpc_security_group_ids              = [aws_security_group.db.id]
  multi_az                            = true
  publicly_accessible                 = false
  deletion_protection                 = true
  backup_retention_period             = 7
  storage_encrypted                   = true
  skip_final_snapshot                 = false
  apply_immediately                   = false
  iam_database_authentication_enabled = true
  monitoring_interval                 = 60
  monitoring_role_arn                 = aws_iam_role.rds_monitoring.arn
  performance_insights_enabled        = true
  performance_insights_kms_key_id     = aws_kms_key.prod_rds.arn
  auto_minor_version_upgrade          = true
  copy_tags_to_snapshot               = true
  parameter_group_name                = aws_db_parameter_group.postgres.name
  kms_key_id                          = aws_kms_key.prod_rds.arn
  enabled_cloudwatch_logs_exports     = ["postgresql", "upgrade"]

  tags = {
    Name        = "prod-db-primary"
    Environment = "Prod"
    Compliance  = "HIPAA"
    Automation  = "Terraform"
  }
}

resource "aws_iam_role" "rds_monitoring" {
  name = "prod-rds-enhanced-monitoring"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "monitoring.rds.amazonaws.com" }
      Action    = "sts:AssumeRole"
    }]
  })
}

resource "aws_iam_role_policy_attachment" "rds_monitoring" {
  role       = aws_iam_role.rds_monitoring.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonRDSEnhancedMonitoringRole"
}

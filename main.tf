# ==============================================================================
# DATA SOURCES
# ==============================================================================

# Latest Amazon Linux 2023 AMI
data "aws_ami" "amazon_linux_2023" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-*-kernel-*-x86_64"]
  }

  filter {
    name   = "state"
    values = ["available"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

# Current AWS Account ID
data "aws_caller_identity" "current" {}

# Current AWS Region
data "aws_region" "current" {}

# ==============================================================================
# VPC MODULE (T013)
# ==============================================================================

module "vpc" {
  source  = "app.terraform.io/hashi-demos-apj/vpc/aws"
  version = "~> 6.5.0"

  name = "${local.name_prefix}-vpc"
  cidr = var.vpc_cidr

  azs             = var.availability_zones
  private_subnets = [for k, v in var.availability_zones : cidrsubnet(var.vpc_cidr, 8, k + 1)]
  public_subnets  = [for k, v in var.availability_zones : cidrsubnet(var.vpc_cidr, 8, k + 101)]

  # NAT Gateway Configuration (single NAT for cost optimization in dev)
  enable_nat_gateway = true
  single_nat_gateway = true

  # DNS Configuration
  enable_dns_hostnames = true
  enable_dns_support   = true

  # VPC Flow Logs (will be configured in Phase 5)
  enable_flow_log                      = var.enable_vpc_flow_logs
  create_flow_log_cloudwatch_iam_role  = var.enable_vpc_flow_logs
  create_flow_log_cloudwatch_log_group = var.enable_vpc_flow_logs

  tags = merge(
    local.common_tags,
    {
      Name = "${local.name_prefix}-vpc"
    }
  )

  public_subnet_tags = {
    "Type" = "public"
  }

  private_subnet_tags = {
    "Type" = "private"
  }
}

# ==============================================================================
# KMS KEY FOR EBS ENCRYPTION (T014-T016)
# ==============================================================================

resource "aws_kms_key" "ebs" {
  description             = "KMS key for EBS volume encryption - ${var.environment}"
  deletion_window_in_days = 7
  enable_key_rotation     = true

  tags = merge(
    local.common_tags,
    {
      Name = "${local.name_prefix}-ebs-key"
    }
  )
}

resource "aws_kms_key_policy" "ebs" {
  key_id = aws_kms_key.ebs.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "Enable IAM User Permissions"
        Effect = "Allow"
        Principal = {
          AWS = "arn:aws:iam::${data.aws_caller_identity.current.account_id}:root"
        }
        Action   = "kms:*"
        Resource = "*"
      },
      {
        Sid    = "Allow EC2 to use the key"
        Effect = "Allow"
        Principal = {
          Service = "ec2.amazonaws.com"
        }
        Action = [
          "kms:Decrypt",
          "kms:GenerateDataKey",
          "kms:DescribeKey"
        ]
        Resource = "*"
        Condition = {
          StringEquals = {
            "kms:ViaService" = "ec2.${data.aws_region.current.id}.amazonaws.com"
          }
        }
      },
      {
        Sid    = "Allow Auto Scaling to use the key"
        Effect = "Allow"
        Principal = {
          Service = "autoscaling.amazonaws.com"
        }
        Action = [
          "kms:Decrypt",
          "kms:GenerateDataKey",
          "kms:DescribeKey"
        ]
        Resource = "*"
        Condition = {
          StringEquals = {
            "kms:ViaService" = "ec2.${data.aws_region.current.id}.amazonaws.com"
          }
        }
      },
      {
        Sid    = "Allow attachment of persistent resources"
        Effect = "Allow"
        Principal = {
          Service = [
            "ec2.amazonaws.com",
            "autoscaling.amazonaws.com"
          ]
        }
        Action   = "kms:CreateGrant"
        Resource = "*"
        Condition = {
          Bool = {
            "kms:GrantIsForAWSResource" = "true"
          }
        }
      }
    ]
  })
}

resource "aws_kms_alias" "ebs" {
  name          = "alias/${local.name_prefix}-ebs-encryption"
  target_key_id = aws_kms_key.ebs.key_id
}

# ==============================================================================
# IAM ROLE FOR EC2 INSTANCES (T017-T020)
# ==============================================================================

resource "aws_iam_role" "instance" {
  name = "${local.name_prefix}-instance-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "ec2.amazonaws.com"
        }
      }
    ]
  })

  tags = merge(
    local.common_tags,
    {
      Name = "${local.name_prefix}-instance-role"
    }
  )
}

resource "aws_iam_role_policy" "cloudwatch_logs" {
  name = "${local.name_prefix}-cloudwatch-logs-policy"
  role = aws_iam_role.instance.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "logs:CreateLogGroup",
          "logs:CreateLogStream",
          "logs:PutLogEvents",
          "logs:DescribeLogStreams"
        ]
        Resource = "arn:aws:logs:${data.aws_region.current.id}:${data.aws_caller_identity.current.account_id}:log-group:/aws/ec2/${var.environment}-*"
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "ssm" {
  role       = aws_iam_role.instance.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_instance_profile" "instance" {
  name = "${local.name_prefix}-instance-profile"
  role = aws_iam_role.instance.name

  tags = merge(
    local.common_tags,
    {
      Name = "${local.name_prefix}-instance-profile"
    }
  )
}

# ==============================================================================
# SECURITY GROUP MODULES (T021-T022)
# ==============================================================================

# ALB Security Group
module "alb_sg" {
  source  = "app.terraform.io/hashi-demos-apj/security-group/aws"
  version = "~> 5.3.1"

  name        = "${local.name_prefix}-alb-sg"
  description = "Security group for Application Load Balancer - ${var.environment}"
  vpc_id      = module.vpc.vpc_id

  # Allow HTTP from internet (use https-443-tcp for production)
  ingress_rules       = ["http-80-tcp"]
  ingress_cidr_blocks = ["0.0.0.0/0"]

  # Allow egress to VPC CIDR (for ALB to reach instances)
  egress_with_cidr_blocks = [
    {
      rule        = "http-80-tcp"
      cidr_blocks = module.vpc.vpc_cidr_block
    }
  ]

  tags = merge(
    local.common_tags,
    {
      Name = "${local.name_prefix}-alb-sg"
    }
  )
}

# Instance Security Group
module "instance_sg" {
  source  = "app.terraform.io/hashi-demos-apj/security-group/aws"
  version = "~> 5.3.1"

  name        = "${local.name_prefix}-asg-instances-sg"
  description = "Security group for ASG instances - ALB traffic only - ${var.environment}"
  vpc_id      = module.vpc.vpc_id

  # Allow HTTP from ALB security group only
  computed_ingress_with_source_security_group_id = [
    {
      rule                     = "http-80-tcp"
      source_security_group_id = module.alb_sg.security_group_id
    }
  ]
  number_of_computed_ingress_with_source_security_group_id = 1

  # Allow all outbound (restrict in production)
  egress_rules = ["all-all"]

  tags = merge(
    local.common_tags,
    {
      Name = "${local.name_prefix}-asg-instances-sg"
    }
  )
}

# ==============================================================================
# APPLICATION LOAD BALANCER MODULE (T023-T026)
# ==============================================================================

module "alb" {
  source  = "app.terraform.io/hashi-demos-apj/alb/aws"
  version = "~> 10.1.0"

  name               = "${local.name_prefix}-app-alb"
  load_balancer_type = "application"
  vpc_id             = module.vpc.vpc_id
  subnets            = module.vpc.public_subnets
  security_groups    = [module.alb_sg.security_group_id]

  internal                   = false
  enable_deletion_protection = false # Development environment

  # Target Group Configuration
  target_groups = {
    asg_targets = {
      name_prefix          = "asg-"
      protocol             = "HTTP"
      port                 = 80
      target_type          = "instance"
      vpc_id               = module.vpc.vpc_id
      deregistration_delay = 30
      create_attachment    = false # ASG handles target registration

      # Health Check Configuration
      health_check = {
        enabled             = true
        healthy_threshold   = 3
        interval            = 30
        matcher             = "200"
        path                = "/"
        port                = "traffic-port"
        protocol            = "HTTP"
        timeout             = 5
        unhealthy_threshold = 2
      }

      tags = merge(
        local.common_tags,
        {
          Name = "${local.name_prefix}-asg-tg"
        }
      )
    }
  }

  # Listener Configuration
  listeners = {
    http = {
      port     = 80
      protocol = "HTTP"

      forward = {
        target_group_key = "asg_targets"
      }
    }
  }

  tags = merge(
    local.common_tags,
    {
      Name = "${local.name_prefix}-app-alb"
    }
  )
}

# ==============================================================================
# AUTO SCALING GROUP MODULE (T027-T032)
# ==============================================================================

module "asg" {
  source  = "app.terraform.io/hashi-demos-apj/autoscaling/aws"
  version = "~> 9.0.2"

  name = "${local.name_prefix}-web-asg"

  # Auto Scaling Group Configuration
  min_size         = var.min_size
  max_size         = var.max_size
  desired_capacity = var.desired_capacity

  vpc_zone_identifier = module.vpc.private_subnets

  # Health Check Configuration
  health_check_type         = "ELB"
  health_check_grace_period = 600 # Increased to 10 minutes for instance initialization

  # Traffic Source Attachments (Target Group)
  traffic_source_attachments = {
    asg_targets = {
      traffic_source_identifier = module.alb.target_groups["asg_targets"].arn
      traffic_source_type       = "elbv2"
    }
  }

  # Launch Template Configuration
  create_launch_template = true
  launch_template_name   = "${local.name_prefix}-lt"
  update_default_version = true

  image_id      = coalesce(var.ami_id, data.aws_ami.amazon_linux_2023.id)
  instance_type = var.instance_type

  # IAM Instance Profile
  iam_instance_profile_arn = aws_iam_instance_profile.instance.arn

  # Security Groups
  security_groups = [module.instance_sg.security_group_id]

  # Monitoring
  enable_monitoring = true

  # Block Device Mappings with EBS Encryption
  block_device_mappings = [
    {
      device_name = "/dev/xvda"
      ebs = {
        volume_size           = 20
        volume_type           = "gp3"
        encrypted             = true
        kms_key_id            = aws_kms_key.ebs.arn
        delete_on_termination = true
      }
    }
  ]

  # Metadata Options for IMDSv2 Enforcement
  metadata_options = {
    http_endpoint               = "enabled"
    http_tokens                 = "required" # Enforce IMDSv2
    http_put_response_hop_limit = 1
    instance_metadata_tags      = "enabled"
  }

  # User Data
  user_data = base64encode(local.user_data)

  tags = merge(
    local.common_tags,
    {
      Name = "${local.name_prefix}-asg"
    }
  )

  # Instance Tags
  tag_specifications = [
    {
      resource_type = "instance"
      tags = merge(
        local.common_tags,
        {
          Name = "${local.name_prefix}-web-instance"
        }
      )
    },
    {
      resource_type = "volume"
      tags = merge(
        local.common_tags,
        {
          Name = "${local.name_prefix}-web-volume"
        }
      )
    }
  ]
}

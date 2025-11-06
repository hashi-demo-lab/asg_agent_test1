# Environment Configuration
variable "environment" {
  description = "Deployment environment (dev, staging, prod)"
  type        = string

  validation {
    condition     = contains(["development", "staging", "production"], var.environment)
    error_message = "Environment must be development, staging, or production."
  }
}

variable "project_name" {
  description = "Project name used in resource naming"
  type        = string
  default     = "asg-alb-demo"
}

# AWS Region Configuration
variable "region" {
  description = "AWS region for resource deployment"
  type        = string
  default     = "ap-southeast-2"

  validation {
    condition     = var.region == "ap-southeast-2"
    error_message = "Region must be ap-southeast-2 for this deployment."
  }
}

# VPC Configuration
variable "vpc_cidr" {
  description = "CIDR block for VPC"
  type        = string
}

variable "availability_zones" {
  description = "List of availability zones for multi-AZ deployment"
  type        = list(string)
}

# EC2 Instance Configuration
variable "instance_type" {
  description = "EC2 instance type for auto-scaling group"
  type        = string
  default     = "t3.micro"
}

variable "ami_id" {
  description = "AMI ID for EC2 instances (Amazon Linux 2023)"
  type        = string
}

# Auto Scaling Configuration
variable "min_size" {
  description = "Minimum number of instances in auto-scaling group"
  type        = number
  default     = 2

  validation {
    condition     = var.min_size >= 2
    error_message = "Minimum size must be at least 2 for high availability."
  }
}

variable "max_size" {
  description = "Maximum number of instances in auto-scaling group"
  type        = number
  default     = 4

  validation {
    condition     = var.max_size >= var.min_size
    error_message = "Maximum size must be greater than or equal to minimum size."
  }
}

variable "desired_capacity" {
  description = "Desired number of instances in auto-scaling group"
  type        = number
  default     = 2
}

variable "cpu_target" {
  description = "Target CPU utilization percentage for auto-scaling"
  type        = number
  default     = 50.0
}

# Monitoring and Logging Configuration
variable "enable_cloudtrail" {
  description = "Enable CloudTrail multi-region trail"
  type        = bool
  default     = true
}

variable "enable_vpc_flow_logs" {
  description = "Enable VPC Flow Logs to CloudWatch"
  type        = bool
  default     = true
}

variable "log_retention_days" {
  description = "CloudWatch log retention period in days"
  type        = number
  default     = 90
}

variable "alb_access_logs_enabled" {
  description = "Enable ALB access logs to S3"
  type        = bool
  default     = true
}

# Common Tags
variable "common_tags" {
  description = "Common tags to apply to all resources"
  type        = map(string)
  default     = {}
}

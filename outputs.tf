# ==============================================================================
# VPC OUTPUTS
# ==============================================================================

output "vpc_id" {
  description = "ID of the VPC"
  value       = module.vpc.vpc_id
}

output "vpc_cidr_block" {
  description = "CIDR block of the VPC"
  value       = module.vpc.vpc_cidr_block
}

output "private_subnets" {
  description = "List of private subnet IDs"
  value       = module.vpc.private_subnets
}

output "public_subnets" {
  description = "List of public subnet IDs"
  value       = module.vpc.public_subnets
}

# ==============================================================================
# ALB OUTPUTS
# ==============================================================================

output "alb_dns_name" {
  description = "DNS name of the Application Load Balancer"
  value       = module.alb.dns_name
}

output "alb_arn" {
  description = "ARN of the Application Load Balancer"
  value       = module.alb.id
}

output "alb_zone_id" {
  description = "Zone ID of the Application Load Balancer"
  value       = module.alb.zone_id
}

output "target_group_arn" {
  description = "ARN of the target group"
  value       = module.alb.target_groups["asg_targets"].arn
}

# ==============================================================================
# AUTO SCALING GROUP OUTPUTS
# ==============================================================================

output "autoscaling_group_name" {
  description = "Name of the Auto Scaling Group"
  value       = module.asg.autoscaling_group_name
}

output "autoscaling_group_arn" {
  description = "ARN of the Auto Scaling Group"
  value       = module.asg.autoscaling_group_arn
}

output "launch_template_id" {
  description = "ID of the launch template"
  value       = module.asg.launch_template_id
}

output "launch_template_latest_version" {
  description = "Latest version of the launch template"
  value       = module.asg.launch_template_latest_version
}

# ==============================================================================
# SECURITY GROUP OUTPUTS
# ==============================================================================

output "alb_security_group_id" {
  description = "ID of the ALB security group"
  value       = module.alb_sg.security_group_id
}

output "instance_security_group_id" {
  description = "ID of the instance security group"
  value       = module.instance_sg.security_group_id
}

# ==============================================================================
# IAM OUTPUTS
# ==============================================================================

output "instance_role_arn" {
  description = "ARN of the IAM role for EC2 instances"
  value       = aws_iam_role.instance.arn
}

output "instance_profile_arn" {
  description = "ARN of the IAM instance profile"
  value       = aws_iam_instance_profile.instance.arn
}

# ==============================================================================
# KMS OUTPUTS
# ==============================================================================

output "kms_key_id" {
  description = "ID of the KMS key for EBS encryption"
  value       = aws_kms_key.ebs.id
}

output "kms_key_arn" {
  description = "ARN of the KMS key for EBS encryption"
  value       = aws_kms_key.ebs.arn
}

# ==============================================================================
# DEPLOYMENT INFO
# ==============================================================================

output "environment" {
  description = "Deployment environment"
  value       = var.environment
}

output "region" {
  description = "AWS region"
  value       = var.region
}

output "access_url" {
  description = "URL to access the application"
  value       = "http://${module.alb.dns_name}"
}

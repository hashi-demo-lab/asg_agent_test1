# Data Model: AWS Auto-Scaling Infrastructure

**Feature**: 001-asg-alb-infrastructure
**Date**: 2025-11-06
**Purpose**: Define infrastructure entities, their attributes, and relationships

---

## Overview

This data model describes the AWS infrastructure entities for the auto-scaling application load balancer solution. Unlike application data models, this represents infrastructure components and their dependencies.

---

## Entities

### 1. VPC (Virtual Private Cloud)

**Purpose**: Network foundation providing isolation and connectivity

**Attributes**:
- `vpc_id` (string, output) - Unique identifier for the VPC
- `cidr_block` (string, required) - IP address range (e.g., "10.0.0.0/16")
- `enable_dns_hostnames` (boolean) - Enable DNS hostname resolution
- `enable_dns_support` (boolean) - Enable DNS support
- `tags` (map) - Resource tags for identification

**Relationships**:
- Contains: Subnets (public and private)
- Referenced by: Security Groups, ALB, Auto Scaling Group
- Enables: VPC Flow Logs

**Lifecycle**: Created first, deleted last (after all dependent resources)

---

### 2. Subnet

**Purpose**: Network segments within availability zones

**Attributes**:
- `subnet_id` (string, output) - Unique identifier
- `cidr_block` (string, required) - Subnet IP range
- `availability_zone` (string, required) - Physical AZ location
- `map_public_ip_on_launch` (boolean) - Auto-assign public IPs
- `type` (enum: public, private) - Subnet classification

**Relationships**:
- Belongs to: VPC
- Contains: EC2 instances (private), ALB nodes (public)
- Uses: Route tables, Network ACLs

**Constraints**:
- Minimum 2 subnets across 2 AZs for high availability
- Public subnets for ALB (internet-facing)
- Private subnets for EC2 instances (protected)

---

### 3. Security Group

**Purpose**: Virtual firewall controlling network access

**Attributes**:
- `security_group_id` (string, output) - Unique identifier
- `name` (string, required) - Descriptive name
- `description` (string) - Purpose description
- `ingress_rules` (list) - Inbound traffic rules
- `egress_rules` (list) - Outbound traffic rules
- `tags` (map) - Resource tags

**Rule Structure**:
```hcl
{
  from_port        = number
  to_port          = number
  protocol         = string  # tcp, udp, icmp, all
  cidr_blocks      = list(string)  # OR
  source_security_group_id = string
}
```

**Types**:
1. **ALB Security Group**:
   - Ingress: HTTP (80) from 0.0.0.0/0
   - Egress: HTTP (80) to VPC CIDR

2. **Instance Security Group**:
   - Ingress: HTTP (80) from ALB security group only
   - Egress: All traffic (for internet access via NAT)

**Relationships**:
- Belongs to: VPC
- Attached to: ALB, EC2 instances
- References: Other security groups (for source/destination rules)

---

### 4. IAM Role

**Purpose**: Define permissions for EC2 instances

**Attributes**:
- `role_arn` (string, output) - Amazon Resource Name
- `role_name` (string, required) - Role identifier
- `assume_role_policy` (json) - Trust policy (who can assume)
- `policies` (list) - Attached permission policies

**Policies**:
1. **CloudWatch Logs Policy**:
   - Actions: CreateLogGroup, CreateLogStream, PutLogEvents
   - Resource: log-group:/aws/ec2/dev-*

2. **Systems Manager Policy** (AWS managed):
   - Policy ARN: arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore
   - Purpose: Patching and management

**Relationships**:
- Assumed by: EC2 instances via instance profile
- Grants access to: CloudWatch Logs, Systems Manager

**Security Principle**: Least privilege - only required permissions

---

### 5. Launch Template

**Purpose**: Define EC2 instance configuration

**Attributes**:
- `launch_template_id` (string, output) - Unique identifier
- `launch_template_name` (string, required) - Template name
- `image_id` (string, required) - AMI ID (Amazon Linux 2023)
- `instance_type` (string, required) - Instance size (t3.micro)
- `key_name` (string, optional) - SSH key pair
- `user_data` (string, base64) - Initialization script
- `iam_instance_profile` (string) - IAM role ARN
- `security_groups` (list) - Security group IDs
- `block_device_mappings` (list) - EBS volume configuration
- `metadata_options` (object) - IMDSv2 settings

**Block Device Mapping**:
```hcl
{
  device_name = "/dev/xvda"
  ebs = {
    volume_size = 20  # GB
    volume_type = "gp3"
    encrypted   = true
    kms_key_id  = aws_kms_key.ebs.arn
    delete_on_termination = true
  }
}
```

**Metadata Options** (IMDSv2):
```hcl
{
  http_endpoint               = "enabled"
  http_tokens                 = "required"  # IMDSv2 only
  http_put_response_hop_limit = 1
  instance_metadata_tags      = "enabled"
}
```

**Relationships**:
- Used by: Auto Scaling Group
- References: IAM instance profile, security groups, KMS key
- Defines: EC2 instance configuration

---

### 6. Auto Scaling Group

**Purpose**: Manage dynamic EC2 instance lifecycle

**Attributes**:
- `autoscaling_group_name` (string, output) - Unique name
- `min_size` (number, required) - Minimum instances (2)
- `max_size` (number, required) - Maximum instances (4)
- `desired_capacity` (number, required) - Initial count (2)
- `health_check_type` (enum: EC2, ELB) - Health check method
- `health_check_grace_period` (number) - Seconds before checks (300)
- `vpc_zone_identifier` (list) - Subnet IDs
- `target_group_arns` (list) - ALB target groups
- `launch_template` (object) - Launch template reference

**Relationships**:
- Uses: Launch Template
- Deploys to: Private Subnets across 2 AZs
- Registers with: ALB Target Group
- Monitored by: CloudWatch, ALB health checks
- Controlled by: Scaling Policies

**Lifecycle Events**:
1. Instance launched from launch template
2. Initialization (user data execution)
3. Health check grace period (300 seconds)
4. ALB health checks begin
5. Instance marked healthy → receives traffic
6. Continuous health monitoring
7. Unhealthy instance → replaced automatically

---

### 7. Scaling Policy

**Purpose**: Define auto-scaling behavior based on metrics

**Attributes**:
- `policy_name` (string, required) - Policy identifier
- `policy_type` (enum) - TargetTrackingScaling, StepScaling, SimpleScaling
- `autoscaling_group_name` (string, required) - Target ASG
- `target_value` (number) - Desired metric value (50.0 for 50% CPU)
- `predefined_metric_type` (string) - ASGAverageCPUUtilization

**Configuration**:
```hcl
{
  policy_type = "TargetTrackingScaling"
  target_tracking_configuration = {
    predefined_metric_specification = {
      predefined_metric_type = "ASGAverageCPUUtilization"
    }
    target_value = 50.0
  }
}
```

**Behavior**:
- Scale up: CPU > 50% → add instances
- Scale down: CPU < 50% → remove instances
- Cooldown: Wait before next scaling action
- Respect min/max size constraints

**Relationships**:
- Belongs to: Auto Scaling Group
- Monitors: CloudWatch metrics
- Triggers: Scale up/down actions

---

### 8. Application Load Balancer

**Purpose**: Distribute traffic across healthy instances

**Attributes**:
- `load_balancer_arn` (string, output) - Unique identifier
- `dns_name` (string, output) - Public DNS endpoint
- `name` (string, required) - Load balancer name
- `load_balancer_type` (enum: application) - ALB type
- `internal` (boolean) - Internal vs internet-facing (false)
- `subnets` (list) - Public subnet IDs
- `security_groups` (list) - Security group IDs
- `enable_deletion_protection` (boolean) - Prevent accidental deletion (false for dev)
- `enable_cross_zone_load_balancing` (boolean) - Distribute across AZs (true)

**Relationships**:
- Deployed to: Public Subnets across 2 AZs
- Protected by: ALB Security Group
- Routes to: Target Group
- Monitors: Target health
- Logs to: S3 bucket (access logs)

**Traffic Flow**:
```
Internet → ALB (public subnets) → Target Group → EC2 Instances (private subnets)
```

---

### 9. Target Group

**Purpose**: Define routing destination and health checks

**Attributes**:
- `target_group_arn` (string, output) - Unique identifier
- `name` (string, required) - Target group name
- `port` (number) - Traffic port (80)
- `protocol` (enum: HTTP, HTTPS) - Traffic protocol
- `target_type` (enum: instance, ip, lambda) - Target type
- `vpc_id` (string) - VPC identifier
- `deregistration_delay` (number) - Drain time in seconds (30)
- `health_check` (object) - Health check configuration

**Health Check Configuration**:
```hcl
{
  enabled             = true
  healthy_threshold   = 3      # 3 consecutive successes
  unhealthy_threshold = 2      # 2 consecutive failures
  interval            = 30     # Check every 30 seconds
  path                = "/"    # Health check endpoint
  port                = "traffic-port"
  protocol            = "HTTP"
  timeout             = 5      # Response timeout
  matcher             = "200"  # Expected HTTP status
}
```

**Relationships**:
- Belongs to: Application Load Balancer
- Contains: EC2 instances from Auto Scaling Group
- Performs: Health checks on instances
- Referenced by: Listener rules

**States**:
- `initial`: Instance registered, not yet checked
- `healthy`: Passing health checks, receiving traffic
- `unhealthy`: Failing health checks, not receiving traffic
- `draining`: Being deregistered, no new connections

---

### 10. Listener

**Purpose**: Route incoming traffic to target groups

**Attributes**:
- `listener_arn` (string, output) - Unique identifier
- `load_balancer_arn` (string, required) - Parent ALB
- `port` (number, required) - Listening port (80)
- `protocol` (enum, required) - HTTP, HTTPS
- `default_action` (object) - Routing action

**Default Action Types**:
1. **Forward**: Route to target group
2. **Redirect**: HTTP to HTTPS (for production)
3. **Fixed-response**: Return static response

**Configuration**:
```hcl
{
  port     = 80
  protocol = "HTTP"
  default_action = {
    type             = "forward"
    target_group_arn = target_group.arn
  }
}
```

**Relationships**:
- Belongs to: Application Load Balancer
- Routes to: Target Group
- Handles: Incoming HTTP/HTTPS requests

---

### 11. KMS Key

**Purpose**: Encryption key for data at rest

**Attributes**:
- `key_id` (string, output) - Unique identifier
- `arn` (string, output) - Amazon Resource Name
- `description` (string) - Key purpose
- `deletion_window_in_days` (number) - Deletion delay (7 for dev)
- `enable_key_rotation` (boolean) - Annual rotation (true)
- `policy` (json) - Key usage permissions

**Key Policy**:
```hcl
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Sid": "Enable IAM User Permissions",
      "Effect": "Allow",
      "Principal": {"AWS": "arn:aws:iam::ACCOUNT:root"},
      "Action": "kms:*",
      "Resource": "*"
    },
    {
      "Sid": "Allow EC2 to use the key",
      "Effect": "Allow",
      "Principal": {"Service": "ec2.amazonaws.com"},
      "Action": ["kms:Decrypt", "kms:GenerateDataKey", "kms:CreateGrant"],
      "Resource": "*"
    }
  ]
}
```

**Uses**:
- EBS volume encryption
- S3 bucket encryption (logs)
- CloudWatch Logs encryption

**Relationships**:
- Used by: EBS volumes, S3 buckets, CloudWatch Logs
- Managed by: IAM policies
- Rotated: Annually (automatic)

---

### 12. CloudWatch Dashboard

**Purpose**: Visualize infrastructure metrics

**Attributes**:
- `dashboard_name` (string, required) - Dashboard identifier
- `dashboard_body` (json, required) - Widget configuration

**Widget Types**:
1. **Metric Widget**: Display time-series metrics
2. **Alarm Widget**: Show alarm status
3. **Text Widget**: Documentation and notes

**Tracked Metrics**:
- ALB:
  - RequestCount
  - TargetResponseTime
  - HealthyHostCount
  - UnHealthyHostCount
  - HTTPCode_Target_5XX_Count
- Auto Scaling:
  - GroupInServiceInstances
  - GroupPendingInstances
  - GroupTerminatingInstances
- EC2:
  - CPUUtilization
  - NetworkIn/NetworkOut

**Relationships**:
- Monitors: ALB, Auto Scaling Group, EC2 instances
- Displays: CloudWatch metrics
- Refreshes: Every 60 seconds

---

### 13. CloudWatch Alarm

**Purpose**: Alert on metric threshold violations

**Attributes**:
- `alarm_name` (string, required) - Alarm identifier
- `comparison_operator` (enum) - GreaterThanThreshold, LessThanThreshold
- `evaluation_periods` (number) - Consecutive periods to trigger
- `metric_name` (string) - CloudWatch metric name
- `namespace` (string) - AWS service namespace
- `period` (number) - Evaluation period in seconds
- `statistic` (enum) - Average, Sum, Minimum, Maximum
- `threshold` (number) - Trigger value
- `alarm_actions` (list) - SNS topic ARNs

**Example Alarms**:
1. **Unhealthy Targets**:
   - Metric: UnHealthyHostCount
   - Threshold: > 1
   - Action: SNS notification

2. **High HTTP 5xx Errors**:
   - Metric: HTTPCode_Target_5XX_Count
   - Threshold: > 50 per 5 minutes
   - Action: SNS notification

3. **ASG Below Minimum**:
   - Metric: GroupInServiceInstances
   - Threshold: < 2
   - Action: SNS notification

**Relationships**:
- Monitors: CloudWatch metrics
- Triggers: SNS notifications
- Informs: Operations team

---

## Entity Relationships Diagram

```
┌─────────────┐
│     VPC     │
└──────┬──────┘
       │
       ├───────────────┬──────────────────────┐
       │               │                      │
┌──────▼──────┐ ┌─────▼─────┐      ┌─────────▼────────┐
│   Subnets   │ │ Security  │      │   VPC Flow Logs  │
│ (Public/    │ │  Groups   │      └──────────────────┘
│  Private)   │ └─────┬─────┘
└──────┬──────┘       │
       │              ├──────────────┬────────────────┐
       │              │              │                │
       │      ┌───────▼──────┐ ┌────▼─────┐  ┌──────▼──────┐
       │      │     ALB      │ │  Launch  │  │     EC2     │
       │      │              │ │ Template │  │  Instances  │
       │      └───────┬──────┘ └────┬─────┘  └─────────────┘
       │              │              │
       │      ┌───────▼──────┐      │
       │      │   Target     │      │
       │      │    Group     │      │
       │      └───────┬──────┘      │
       │              │              │
       │              └──────┬───────┘
       │                     │
       └─────────────────────▼────────────────┐
                       ┌─────▼──────────┐     │
                       │  Auto Scaling  │     │
                       │     Group      │     │
                       └────────┬───────┘     │
                                │             │
                        ┌───────▼──────┐      │
                        │   Scaling    │      │
                        │   Policies   │      │
                        └──────────────┘      │
                                              │
                        ┌─────────────────────▼─────┐
                        │    CloudWatch Dashboard   │
                        │         & Alarms          │
                        └───────────────────────────┘
```

---

## Data Flow

### 1. Traffic Flow

```
Internet
  ↓
Application Load Balancer (Public Subnets, 2 AZs)
  ↓
ALB Security Group (Allow HTTP from internet)
  ↓
Target Group (Health checks, routing)
  ↓
Instance Security Group (Allow HTTP from ALB only)
  ↓
EC2 Instances (Private Subnets, 2 AZs)
  ↓
NAT Gateway (Private → Internet)
  ↓
Internet (Outbound)
```

### 2. Scaling Flow

```
CloudWatch Metrics (CPU Utilization)
  ↓
Scaling Policy (Target: 50%)
  ↓
Auto Scaling Decision (Scale up/down)
  ↓
Launch Template (New instance configuration)
  ↓
EC2 Instance Launch/Terminate
  ↓
Health Check Grace Period (300s)
  ↓
ALB Health Checks
  ↓
Target Registration (Healthy → Receives traffic)
```

### 3. Monitoring Flow

```
EC2 Instances → CloudWatch Metrics
ALB → CloudWatch Metrics
Auto Scaling Group → CloudWatch Metrics
  ↓
CloudWatch Dashboard (Visualization)
  ↓
CloudWatch Alarms (Threshold monitoring)
  ↓
SNS Notifications (Email, SMS)
```

---

## Constraints and Validation

### High Availability Constraints

- Minimum 2 availability zones
- Minimum 2 instances (one per AZ)
- ALB deployed across all AZs
- Health checks must pass before traffic routing

### Security Constraints

- All EBS volumes must be encrypted
- IMDSv2 must be enforced
- Security groups must follow least privilege
- IAM roles must have minimum required permissions
- No hardcoded credentials anywhere

### Cost Constraints

- Maximum 4 instances (development limit)
- t3.micro instance type only
- Single NAT gateway (not per-AZ)
- 90-day log retention (not 1 year)

### Operational Constraints

- Health check grace period minimum 300 seconds
- Auto-scaling cooldown prevents thrashing
- Target group deregistration delay for graceful shutdown
- CloudWatch alarm evaluation periods prevent false positives

---

## State Transitions

### Instance Lifecycle

```
Pending → InService → Healthy → Serving Traffic
  ↓
Unhealthy → Draining → Terminating → Terminated
  ↓
New Instance Launched (Auto Scaling)
```

### Target Health States

```
initial → healthy → receiving traffic
  ↓
unhealthy → not receiving traffic → draining → removed
```

### Auto Scaling States

```
Desired Capacity = 2
  ↓
CPU > 50% → Scale Up Decision → Launch Instance → Desired Capacity = 3
  ↓
CPU < 50% → Scale Down Decision → Terminate Instance → Desired Capacity = 2
```

---

## References

- [spec.md](./spec.md) - Feature requirements
- [plan.md](./plan.md) - Implementation plan
- [research.md](./research.md) - Module selections and security analysis

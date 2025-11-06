# Quickstart Guide: AWS Auto-Scaling Infrastructure with ALB

**Feature**: 001-asg-alb-infrastructure
**Date**: 2025-11-06
**Target Audience**: DevOps engineers, infrastructure teams

---

## Overview

This guide walks you through deploying a highly available AWS auto-scaling infrastructure with Application Load Balancer in the ap-southeast-2 region. The deployment uses HCP Terraform for state management and includes comprehensive security controls and monitoring.

**Deployment Time**: ~10-15 minutes
**Cost**: ~$30-50/month for development environment

---

## Prerequisites

### Required Tools

- ✅ **Terraform CLI** >= 1.8
- ✅ **Git** for version control
- ✅ **AWS CLI** (optional, for verification)
- ✅ **HCP Terraform Account** with organization access

### Required Access

- ✅ **HCP Terraform Organization**: `hashi-demos-apj`
- ✅ **HCP Terraform Project**: `sandbox`
- ✅ **HCP Terraform Token**: Environment variable `TFE_TOKEN` set
- ✅ **AWS Credentials**: Pre-configured in HCP Terraform workspace variable sets

### Knowledge Requirements

- Basic understanding of AWS networking (VPC, subnets, security groups)
- Familiarity with Terraform syntax and workflows
- Understanding of auto-scaling concepts

---

## Architecture Overview

```
┌──────────────────────────────────────────────────────────────────┐
│                        Internet                                  │
└───────────────────────────┬──────────────────────────────────────┘
                            │
                ┌───────────▼────────────┐
                │                        │
                │   Application Load      │
                │   Balancer (Public)    │
                │   HTTP Listener:80     │
                │                        │
                └───────────┬────────────┘
                            │
        ┌───────────────────┴────────────────────┐
        │                                        │
┌───────▼─────────┐               ┌─────────────▼────────┐
│   ap-southeast  │               │   ap-southeast-2b    │
│       -2a       │               │                      │
│                 │               │                      │
│  ┌───────────┐  │               │  ┌───────────┐      │
│  │ EC2       │  │               │  │ EC2       │      │
│  │ Instance  │  │               │  │ Instance  │      │
│  │ (Private) │  │               │  │ (Private) │      │
│  └───────────┘  │               │  └───────────┘      │
│                 │               │                      │
│  ┌───────────┐  │               │  ┌───────────┐      │
│  │ NAT       │  │               │  │ NAT       │      │
│  │ Gateway   │  │               │  │ Gateway   │      │
│  └───────────┘  │               │  └───────────┘      │
└─────────────────┘               └──────────────────────┘

Auto Scaling Group (Min: 2, Max: 4)
Target Tracking: 50% CPU Utilization
```

---

## Step 1: Environment Setup

### 1.1 Configure HCP Terraform Credentials

```bash
# Set your HCP Terraform token
export TFE_TOKEN="your-terraform-cloud-token"

# Create Terraform CLI configuration
mkdir -p ~/.terraform.d
cat > ~/.terraform.d/credentials.tfrc.json << EOF
{
  "credentials": {
    "app.terraform.io": {
      "token": "$TFE_TOKEN"
    }
  }
}
EOF
```

**Verification**:
```bash
# Verify token is set
echo $TFE_TOKEN

# Test HCP Terraform connectivity
terraform login
```

### 1.2 Clone Repository and Checkout Branch

```bash
# Clone the repository
git clone <repository-url>
cd asg_agent_test1

# Checkout the feature branch
git checkout 001-asg-alb-infrastructure

# Verify current branch
git branch --show-current
```

---

## Step 2: Configure Variables

### 2.1 Create Variables File

Copy the example variables file and customize:

```bash
# Copy example file
cp sandbox.auto.tfvars.example sandbox.auto.tfvars

# Edit variables
vi sandbox.auto.tfvars  # or use your preferred editor
```

### 2.2 Required Variables

Edit `sandbox.auto.tfvars` with the following values:

```hcl
# Environment Configuration
environment = "development"
region      = "ap-southeast-2"

# Network Configuration
vpc_cidr           = "10.0.0.0/16"
availability_zones = ["ap-southeast-2a", "ap-southeast-2b"]

# Compute Configuration
instance_type    = "t3.micro"
ami_id           = "ami-0c635ee4f691a2e06"  # Amazon Linux 2023 in ap-southeast-2

# Auto Scaling Configuration
min_size         = 2
max_size         = 4
desired_capacity = 2
cpu_target       = 50  # Target 50% CPU utilization

# Monitoring Configuration
enable_cloudtrail      = true
enable_vpc_flow_logs   = true
log_retention_days     = 90
alb_access_logs_enabled = true

# Tags
tags = {
  Environment  = "development"
  Project      = "asg-alb-infrastructure"
  ManagedBy    = "terraform"
  Owner        = "your-team-name"
  CostCenter   = "engineering"
}
```

**Important Notes**:
- AWS credentials are pre-configured in HCP Terraform workspace variable sets
- Do NOT add AWS access keys or secrets to this file
- `ami_id` should be the latest Amazon Linux 2023 AMI for ap-southeast-2

### 2.3 Find Latest AMI (Optional)

To find the latest Amazon Linux 2023 AMI:

```bash
aws ec2 describe-images \
  --owners amazon \
  --filters "Name=name,Values=al2023-ami-2023.*-kernel-*-x86_64" \
  --query 'sort_by(Images, &CreationDate)[-1].[ImageId,Name,CreationDate]' \
  --region ap-southeast-2 \
  --output table
```

---

## Step 3: Initialize Terraform

### 3.1 Initialize Terraform Backend

```bash
# Initialize Terraform (downloads providers and configures backend)
terraform init

# Expected output:
# Initializing Terraform Cloud...
# Initializing provider plugins...
# - hashicorp/aws v6.19.0
# Terraform Cloud has been successfully initialized!
```

**What this does**:
- Downloads required providers (AWS ~> 6.19)
- Configures HCP Terraform backend connection
- Initializes workspace: `sandbox_asg_agent_test1`
- Locks provider versions

### 3.2 Validate Configuration

```bash
# Validate Terraform syntax
terraform validate

# Expected output:
# Success! The configuration is valid.
```

### 3.3 Format Code

```bash
# Format Terraform files
terraform fmt -recursive

# Review changes (if any)
git diff
```

---

## Step 4: Review Terraform Plan

### 4.1 Run Terraform Plan

```bash
# Generate execution plan
terraform plan -out=tfplan

# Review planned changes
terraform show tfplan
```

**Expected Resources** (approximately 25-30 resources):
- 1 VPC
- 4 Subnets (2 public, 2 private)
- 3 Security Groups (ALB, instances, VPC endpoints)
- 1 Internet Gateway
- 1-2 NAT Gateways
- 1 Application Load Balancer
- 1 Target Group
- 1 Listener
- 1 Auto Scaling Group
- 1 Launch Template
- 1-2 Scaling Policies
- 2-3 KMS Keys
- 1 IAM Role + Instance Profile
- 1 CloudWatch Dashboard
- 3-5 CloudWatch Alarms
- 1 VPC Flow Log
- 1 CloudTrail (if enabled)
- S3 Buckets for logs

### 4.2 Review Security Controls

Verify the plan includes:
- ✅ EBS encryption enabled on all volumes
- ✅ IMDSv2 enforced in launch template
- ✅ Security groups with restricted ingress
- ✅ IAM roles with least privilege
- ✅ VPC Flow Logs enabled
- ✅ CloudTrail enabled (multi-region)
- ✅ S3 buckets with encryption
- ✅ CloudWatch alarms configured

**Example Plan Output**:
```hcl
# module.asg.aws_launch_template.this[0] will be created
+ resource "aws_launch_template" "this" {
    + metadata_options {
        + http_endpoint               = "enabled"
        + http_tokens                 = "required"  # ✅ IMDSv2
        + http_put_response_hop_limit = 1
      }
    + block_device_mappings {
        + ebs {
            + encrypted   = true  # ✅ Encryption
            + kms_key_id  = (known after apply)
          }
      }
  }
```

---

## Step 5: Deploy Infrastructure

### 5.1 Apply Terraform Configuration

```bash
# Apply the plan
terraform apply tfplan

# HCP Terraform will execute the run remotely
# Monitor progress in the terminal or HCP Terraform UI
# URL: https://app.terraform.io/app/hashi-demos-apj/workspaces/sandbox_asg_agent_test1/runs
```

**Deployment Progress**:
```
Phase 1: VPC and Networking (2-3 minutes)
  ✓ VPC created
  ✓ Subnets created
  ✓ Internet Gateway attached
  ✓ NAT Gateway provisioned
  ✓ Route tables configured

Phase 2: Security and IAM (1-2 minutes)
  ✓ Security groups created
  ✓ IAM roles and policies created
  ✓ KMS keys provisioned

Phase 3: Load Balancing (2-3 minutes)
  ✓ Application Load Balancer created
  ✓ Target group configured
  ✓ Health checks defined
  ✓ Listener attached

Phase 4: Auto Scaling (3-4 minutes)
  ✓ Launch template created
  ✓ Auto Scaling Group launched
  ✓ Instances starting (2)
  ✓ Health checks passing
  ✓ Targets registered with ALB

Phase 5: Monitoring (1-2 minutes)
  ✓ CloudWatch Dashboard created
  ✓ CloudWatch Alarms configured
  ✓ VPC Flow Logs enabled
  ✓ CloudTrail configured

Total Time: ~10-15 minutes
```

### 5.2 Monitor Deployment

**Terminal Output**:
```
module.vpc.aws_vpc.this[0]: Creating...
module.vpc.aws_vpc.this[0]: Creation complete after 3s [id=vpc-abc123]
...
Apply complete! Resources: 28 added, 0 changed, 0 destroyed.

Outputs:

alb_dns_name = "dev-app-alb-1234567890.ap-southeast-2.elb.amazonaws.com"
vpc_id = "vpc-abc123"
...
```

**HCP Terraform UI**:
1. Navigate to: https://app.terraform.io/app/hashi-demos-apj/workspaces/sandbox_asg_agent_test1
2. Click on the running plan
3. Monitor real-time logs and resource creation

---

## Step 6: Verify Deployment

### 6.1 Check Terraform Outputs

```bash
# View all outputs
terraform output

# Get specific outputs
terraform output alb_dns_name
terraform output vpc_id
terraform output autoscaling_group_name
```

**Expected Outputs**:
```hcl
alb_dns_name = "dev-app-alb-1234567890.ap-southeast-2.elb.amazonaws.com"
vpc_id = "vpc-abc123xyz"
autoscaling_group_name = "dev-web-asg"
private_subnet_ids = ["subnet-123", "subnet-456"]
public_subnet_ids = ["subnet-789", "subnet-012"]
```

### 6.2 Test ALB Connectivity

```bash
# Get ALB DNS name
ALB_DNS=$(terraform output -raw alb_dns_name)

# Test HTTP connectivity
curl http://$ALB_DNS

# Expected: Response from web server (or 503 if instances still initializing)
```

**Note**: It may take 2-5 minutes after `terraform apply` completes for instances to:
1. Complete initialization (user data script)
2. Pass health checks
3. Register with target group
4. Begin receiving traffic

### 6.3 Check Target Health (AWS CLI)

```bash
# Get target group ARN
TG_ARN=$(terraform output -raw target_group_arn)

# Check target health
aws elbv2 describe-target-health \
  --target-group-arn $TG_ARN \
  --region ap-southeast-2

# Expected output:
# {
#     "TargetHealthDescriptions": [
#         {
#             "Target": {
#                 "Id": "i-abc123",
#                 "Port": 80
#             },
#             "HealthCheckPort": "80",
#             "TargetHealth": {
#                 "State": "healthy"
#             }
#         }
#     ]
# }
```

### 6.4 Verify Auto Scaling Group

```bash
# Get ASG name
ASG_NAME=$(terraform output -raw autoscaling_group_name)

# Describe Auto Scaling Group
aws autoscaling describe-auto-scaling-groups \
  --auto-scaling-group-names $ASG_NAME \
  --region ap-southeast-2 \
  --query 'AutoScalingGroups[0].[MinSize,MaxSize,DesiredCapacity,Instances[*].[InstanceId,HealthStatus]]' \
  --output table

# Expected:
# ┌─────────────────────────────────────────────┐
# │DescribeAutoScalingGroups                   │
# ├─────────────────────────────────────────────┤
# │  2  (MinSize)                               │
# │  4  (MaxSize)                               │
# │  2  (DesiredCapacity)                       │
# │    [                                        │
# │      ["i-abc123", "Healthy"],               │
# │      ["i-def456", "Healthy"]                │
# │    ]                                        │
# └─────────────────────────────────────────────┘
```

### 6.5 Access CloudWatch Dashboard

1. Navigate to AWS Console → CloudWatch → Dashboards
2. Find dashboard: `dev-asg-alb-monitoring`
3. Verify metrics are populating:
   - ALB request count
   - Target response time
   - Healthy/Unhealthy host count
   - Auto Scaling group size
   - Instance CPU utilization

**Or via AWS CLI**:
```bash
aws cloudwatch get-dashboard \
  --dashboard-name dev-asg-alb-monitoring \
  --region ap-southeast-2
```

---

## Step 7: Test Auto Scaling

### 7.1 Simulate CPU Load

SSH into an instance and generate CPU load:

```bash
# Get instance ID
INSTANCE_ID=$(aws autoscaling describe-auto-scaling-groups \
  --auto-scaling-group-names $ASG_NAME \
  --region ap-southeast-2 \
  --query 'AutoScalingGroups[0].Instances[0].InstanceId' \
  --output text)

# Connect via SSM (no SSH key required)
aws ssm start-session --target $INSTANCE_ID --region ap-southeast-2

# Inside the instance, generate CPU load
stress-ng --cpu 4 --timeout 300s --metrics-brief

# Monitor scaling in AWS Console or via CLI
watch -n 10 'aws autoscaling describe-auto-scaling-groups \
  --auto-scaling-group-names '$ASG_NAME' \
  --region ap-southeast-2 \
  --query "AutoScalingGroups[0].[DesiredCapacity,Instances[*].InstanceId]"'
```

**Expected Behavior**:
- CPU exceeds 50% → Auto Scaling launches additional instances
- New instances register with target group
- ALB distributes traffic across all healthy instances
- When load decreases → Auto Scaling terminates excess instances

---

## Step 8: Review Security Posture

### 8.1 Verify Encryption

```bash
# Check EBS volumes are encrypted
aws ec2 describe-volumes \
  --filters "Name=tag:Environment,Values=development" \
  --region ap-southeast-2 \
  --query 'Volumes[*].[VolumeId,Encrypted,KmsKeyId]' \
  --output table

# Expected: All volumes show "Encrypted: True"
```

### 8.2 Verify VPC Flow Logs

```bash
# Check VPC Flow Logs status
aws ec2 describe-flow-logs \
  --region ap-southeast-2 \
  --query 'FlowLogs[*].[FlowLogId,ResourceId,FlowLogStatus]' \
  --output table

# Expected: FlowLogStatus = "ACTIVE"
```

### 8.3 Verify CloudTrail

```bash
# Check CloudTrail status
aws cloudtrail describe-trails \
  --region ap-southeast-2 \
  --query 'trailList[*].[Name,IsMultiRegionTrail,LogFileValidationEnabled]' \
  --output table

# Expected: IsMultiRegionTrail = True, LogFileValidationEnabled = True
```

### 8.4 Review Security Groups

```bash
# List security groups
aws ec2 describe-security-groups \
  --filters "Name=tag:Environment,Values=development" \
  --region ap-southeast-2 \
  --query 'SecurityGroups[*].[GroupName,GroupId,IpPermissions]' \
  --output table

# Verify:
# - ALB SG allows HTTP from internet
# - Instance SG allows HTTP from ALB SG only
# - No unrestricted (0.0.0.0/0) ingress to instances
```

---

## Troubleshooting

### Issue: Instances Fail Health Checks

**Symptoms**:
- Targets show "unhealthy" in target group
- ALB returns 503 errors
- CloudWatch alarm triggers

**Diagnosis**:
```bash
# Check target health details
aws elbv2 describe-target-health \
  --target-group-arn $TG_ARN \
  --region ap-southeast-2

# Check instance system log
aws ec2 get-console-output \
  --instance-id $INSTANCE_ID \
  --region ap-southeast-2 \
  --output text
```

**Common Causes**:
1. **User data script failed**:
   - Check CloudWatch Logs: `/aws/ec2/dev-*`
   - Verify web server is running: `systemctl status httpd`

2. **Security group misconfiguration**:
   - Verify instance SG allows traffic from ALB SG
   - Check NACLs aren't blocking traffic

3. **Health check endpoint not responding**:
   - Verify web server is listening on port 80
   - Test locally: `curl http://localhost/`

**Resolution**:
```bash
# SSH into instance via SSM
aws ssm start-session --target $INSTANCE_ID --region ap-southeast-2

# Check web server status
sudo systemctl status httpd  # or nginx, depending on user data

# Restart if needed
sudo systemctl restart httpd

# Test health check endpoint
curl http://localhost/
```

---

### Issue: Auto Scaling Not Triggering

**Symptoms**:
- CPU exceeds 50% but no scale up
- CloudWatch metrics not updating
- Scaling policy not executing

**Diagnosis**:
```bash
# Check scaling policies
aws autoscaling describe-policies \
  --auto-scaling-group-name $ASG_NAME \
  --region ap-southeast-2

# Check scaling activities
aws autoscaling describe-scaling-activities \
  --auto-scaling-group-name $ASG_NAME \
  --max-records 10 \
  --region ap-southeast-2
```

**Common Causes**:
1. **Cooldown period active**:
   - Wait 5 minutes after last scaling activity
   - Check `ScalingActivities` for cooldown status

2. **CloudWatch metrics delayed**:
   - Metrics take 1-2 minutes to aggregate
   - Check CloudWatch for recent CPU data

3. **Already at max capacity**:
   - Verify current instances < max_size (4)

**Resolution**:
- Wait for cooldown period to expire
- Verify target tracking policy is enabled
- Check CloudWatch Logs for scaling policy errors

---

### Issue: Terraform Apply Fails

**Symptoms**:
- `terraform apply` errors during execution
- Resources partially created
- State file corruption

**Common Errors**:

**1. AWS Quota Exceeded**:
```
Error: Error creating VPC: VpcLimitExceeded
```
**Resolution**: Request quota increase or delete unused VPCs

**2. Missing Variables**:
```
Error: Variable not set: ami_id
```
**Resolution**: Ensure `sandbox.auto.tfvars` is present and complete

**3. Backend Authentication Failure**:
```
Error: Failed to authenticate with Terraform Cloud
```
**Resolution**:
```bash
# Re-authenticate
terraform login

# Or set token directly
export TFE_TOKEN="your-token"
```

**4. Resource Already Exists**:
```
Error: Resource already exists: vpc-abc123
```
**Resolution**:
```bash
# Import existing resource
terraform import module.vpc.aws_vpc.this[0] vpc-abc123

# Or destroy conflicting resource
aws ec2 delete-vpc --vpc-id vpc-abc123 --region ap-southeast-2
```

---

## Cleanup

### Option 1: Terraform Destroy (Recommended)

```bash
# Destroy all resources
terraform destroy

# Review destruction plan
# Type 'yes' to confirm

# Verify all resources are deleted
aws ec2 describe-vpcs \
  --filters "Name=tag:Environment,Values=development" \
  --region ap-southeast-2
```

**Expected Deletion Order**:
1. CloudWatch Alarms and Dashboard
2. Auto Scaling Group (instances terminated)
3. Load Balancer and Target Group
4. Launch Template
5. NAT Gateways
6. Internet Gateway
7. Subnets
8. Security Groups
9. VPC
10. IAM Roles and Policies
11. KMS Keys (scheduled for deletion)
12. S3 Buckets (if empty)

**Note**: KMS keys have a 7-day deletion window. They will be marked for deletion but not immediately removed.

### Option 2: Manual Cleanup (If Terraform Fails)

```bash
# Delete Auto Scaling Group
aws autoscaling delete-auto-scaling-group \
  --auto-scaling-group-name $ASG_NAME \
  --force-delete \
  --region ap-southeast-2

# Delete Load Balancer
aws elbv2 delete-load-balancer \
  --load-balancer-arn $ALB_ARN \
  --region ap-southeast-2

# Wait for ALB to delete (2-3 minutes)
sleep 180

# Delete VPC (cascades to subnets, IGW, etc.)
aws ec2 delete-vpc --vpc-id $VPC_ID --region ap-southeast-2
```

---

## Best Practices

### Development Environment

- ✅ Use t3.micro instances for cost savings
- ✅ Single NAT gateway (acceptable for dev)
- ✅ 90-day log retention (vs. 1 year in production)
- ✅ HTTP listener (HTTPS in production)
- ✅ Relaxed health check thresholds
- ✅ Auto-destroy ephemeral workspaces after testing

### Security Hardening

- ✅ Always encrypt EBS volumes with KMS
- ✅ Enforce IMDSv2 on all instances
- ✅ Use IAM roles (never access keys)
- ✅ Enable VPC Flow Logs for forensics
- ✅ Configure CloudTrail for API auditing
- ✅ Restrict security group rules to minimum required
- ✅ Use AWS Systems Manager for instance access (no SSH keys)

### Operational Excellence

- ✅ Tag all resources consistently
- ✅ Monitor CloudWatch alarms
- ✅ Review costs weekly (AWS Cost Explorer)
- ✅ Test auto-scaling behavior monthly
- ✅ Update AMIs quarterly (security patches)
- ✅ Review IAM policies quarterly (least privilege)

---

## Additional Resources

- [Terraform AWS Provider Documentation](https://registry.terraform.io/providers/hashicorp/aws/latest/docs)
- [AWS Auto Scaling User Guide](https://docs.aws.amazon.com/autoscaling/ec2/userguide/)
- [Application Load Balancer Documentation](https://docs.aws.amazon.com/elasticloadbalancing/latest/application/)
- [AWS Well-Architected Framework](https://aws.amazon.com/architecture/well-architected/)
- [HCP Terraform Documentation](https://developer.hashicorp.com/terraform/cloud-docs)

---

## Support

For issues or questions:
- **Infrastructure Team**: your-team-email@example.com
- **HCP Terraform Support**: https://support.hashicorp.com/
- **AWS Support**: https://console.aws.amazon.com/support/

---

## Changelog

- **2025-11-06**: Initial quickstart guide created
- Feature branch: `001-asg-alb-infrastructure`
- Version: 1.0.0

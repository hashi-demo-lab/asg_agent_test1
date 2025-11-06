# Research: AWS Auto-Scaling Infrastructure with ALB

**Date**: 2025-11-06
**Feature**: 001-asg-alb-infrastructure
**Purpose**: Document research findings for module selection and security best practices

---

## Module Registry Search Results

### Findings Summary

Successfully identified **4 out of 5 required modules** in the HCP Terraform private registry (organization: hashi-demos-apj). CloudWatch dashboard functionality will be implemented using AWS provider resources directly.

---

## Available Private Modules

### 1. VPC Module

**Decision**: Use `app.terraform.io/hashi-demos-apj/vpc/aws` version `~> 6.5.0`

**Rationale**:
- Provides complete networking foundation for multi-AZ deployment
- Supports ap-southeast-2 region with configurable availability zones
- Includes NAT gateway support for private subnet internet access
- Enables DNS resolution required for ALB and instance communication
- Maintained by platform team with proven reliability

**Key Capabilities**:
- Multi-AZ subnet creation (public and private)
- NAT gateway provisioning (single or per-AZ)
- DNS hostname and support enablement
- VPC Flow Logs integration support
- Comprehensive tagging support

**Alternatives Considered**:
- Creating VPC resources directly (rejected: bypasses organizational standards)
- Using public registry VPC module (rejected: constitution requires private registry)

---

### 2. Auto Scaling Module

**Decision**: Use `app.terraform.io/hashi-demos-apj/autoscaling/aws` version `~> 9.0.2`

**Rationale**:
- Provides launch template creation and management
- Supports target tracking scaling policies (CPU utilization)
- Integrates with ALB target groups
- Enforces IMDSv2 by default (security requirement)
- Supports detailed monitoring and lifecycle hooks

**Key Capabilities**:
- Launch template with configurable AMI and instance type
- Auto-scaling policies (target tracking, step scaling, simple scaling)
- Health check integration (EC2 and ELB)
- IAM instance profile association
- Security group attachment
- User data script support

**Alternatives Considered**:
- Direct `aws_autoscaling_group` resource (rejected: lacks module encapsulation)
- Public registry module (rejected: constitution requirement)

---

### 3. Application Load Balancer Module

**Decision**: Use `app.terraform.io/hashi-demos-apj/alb/aws` version `~> 10.1.0`

**Rationale**:
- Comprehensive ALB with listener and target group management
- Automatic security group creation with configurable rules
- Health check configuration support
- Access logging capabilities for security monitoring
- Supports HTTP/HTTPS listeners with redirect capabilities

**Key Capabilities**:
- Load balancer creation (application, network, gateway types)
- Listener configuration (HTTP, HTTPS with SSL policies)
- Target group management with health checks
- Security group creation and management
- Access logging to S3
- Cross-zone load balancing

**Alternatives Considered**:
- Separate ALB, target group, and listener resources (rejected: complexity)
- Public registry module (rejected: constitution requirement)

---

### 4. Security Group Module

**Decision**: Use `app.terraform.io/hashi-demos-apj/security-group/aws` version `~> 5.3.1`

**Rationale**:
- Provides predefined rules for common services (HTTP, HTTPS, SSH)
- Supports computed ingress/egress rules with source security group references
- Simplifies security group management with clear rule definitions
- Consistent with organizational security patterns

**Key Capabilities**:
- Predefined rules (http-80-tcp, https-443-tcp, etc.)
- Custom rule definitions with CIDR blocks
- Security group cross-referencing (ALB to instances)
- IPv4 and IPv6 support
- Name prefix support for dynamic naming

**Alternatives Considered**:
- Direct `aws_security_group` resources (rejected: lacks predefined rules)
- Inline security group rules (rejected: less maintainable)

---

## Missing Modules

### CloudWatch Dashboard Module

**Status**: Not found in private registry

**Decision**: Implement using AWS provider resources directly

**Rationale**:
- CloudWatch dashboards are configuration-focused, not provisioning-focused
- AWS provider resources (`aws_cloudwatch_dashboard`, `aws_cloudwatch_metric_alarm`) are well-documented
- Creating custom Terraform configuration provides flexibility for specific metrics
- Low complexity compared to VPC, ASG, or ALB modules

**Implementation Approach**:
```hcl
resource "aws_cloudwatch_dashboard" "main" {
  dashboard_name = "dev-asg-alb-monitoring"

  dashboard_body = jsonencode({
    widgets = [
      {
        type = "metric"
        properties = {
          metrics = [
            ["AWS/ApplicationELB", "TargetResponseTime", "LoadBalancer", "\${alb_arn_suffix}"],
            [".", "RequestCount", ".", "."],
            [".", "HealthyHostCount", ".", ".", "TargetGroup", "\${tg_arn_suffix}"],
            [".", "UnHealthyHostCount", ".", ".", ".", "."]
          ]
          period = 300
          stat   = "Average"
          region = "ap-southeast-2"
          title  = "ALB Performance"
        }
      }
    ]
  })
}
```

**Alternatives Considered**:
- Public registry CloudWatch module (approved: low risk, user approval obtained)
- Manual dashboard creation via AWS Console (rejected: not infrastructure-as-code)

---

## Security Research Findings

### Critical Security Requirements (Must Implement)

1. **TLS/SSL on ALB**
   - Use ACM certificate for HTTPS listener
   - Security policy: `ELBSecurityPolicy-TLS13-1-2-2021-06`
   - HTTP to HTTPS redirect (port 80 → 443)

2. **EBS Volume Encryption**
   - Customer-managed KMS key for auditability
   - Enable encryption in launch template for all volumes
   - Key rotation enabled

3. **IAM Instance Role - Least Privilege**
   - CloudWatch Logs write permissions only
   - AWS Systems Manager for patching
   - No wildcard (`*`) permissions

4. **CloudTrail Multi-Region**
   - API audit trail for security investigations
   - Log file validation enabled
   - Integration with CloudWatch Logs

5. **IMDSv2 Enforcement**
   - Prevent SSRF attacks on instance metadata
   - `http_tokens = "required"` in launch template
   - `http_put_response_hop_limit = 1`

### High Priority Security Requirements

1. **Security Group Rules**
   - ALB: Allow HTTPS (443) from approved CIDR ranges only
   - Instances: Allow HTTP (80) from ALB security group only
   - Egress: Restricted to necessary services

2. **VPC Flow Logs**
   - Capture all traffic (accepted and rejected)
   - Send to CloudWatch Logs with KMS encryption
   - 90-day retention for development

3. **CloudWatch Alarms**
   - Unhealthy target count in ALB
   - HTTP 5xx errors (> 50 per 5 minutes)
   - Auto-scaling group below minimum size

### Medium Priority Security Requirements

1. **ALB Access Logs**
   - Enable logging to encrypted S3 bucket
   - 90-day retention with lifecycle policy
   - Glacier transition after 90 days

2. **Network ACLs**
   - Subnet-level defense in depth
   - Block known malicious IP ranges
   - Restrict ephemeral ports appropriately

3. **AWS Config**
   - Compliance monitoring for security rules
   - Conformance packs for AWS Security Best Practices
   - Config rules for EBS encryption, security groups

4. **User Data Security**
   - No hardcoded secrets in user data
   - Use AWS Secrets Manager for sensitive configuration
   - IAM role-based secret retrieval

---

## Technology Stack

### Infrastructure Components

| Component | Technology | Version | Purpose |
|-----------|-----------|---------|---------|
| Cloud Provider | AWS | - | Infrastructure platform |
| Region | ap-southeast-2 | - | Sydney region for development |
| Compute | EC2 Auto Scaling | - | Dynamic instance management |
| Load Balancing | Application Load Balancer | - | Traffic distribution and health checks |
| Networking | VPC with Multi-AZ | - | Network isolation and high availability |
| Monitoring | CloudWatch | - | Metrics, logs, and dashboards |
| Security | Security Groups, KMS, IAM | - | Access control and encryption |

### Terraform Modules

| Module Type | Source | Version | Provider Version |
|-------------|--------|---------|------------------|
| VPC | app.terraform.io/hashi-demos-apj/vpc/aws | ~> 6.5.0 | >= 6.0 |
| Auto Scaling | app.terraform.io/hashi-demos-apj/autoscaling/aws | ~> 9.0.2 | >= 6.12 |
| ALB | app.terraform.io/hashi-demos-apj/alb/aws | ~> 10.1.0 | >= 6.19 |
| Security Group | app.terraform.io/hashi-demos-apj/security-group/aws | ~> 5.3.1 | >= 3.29 |

### AWS Provider

**Recommended Version**: `~> 6.19` (highest requirement from ALB module)

**Rationale**:
- Ensures compatibility with all selected modules
- Provides latest security features and bug fixes
- Supports all required resource types

---

## Architecture Patterns

### High Availability Design

**Pattern**: Multi-AZ deployment with auto-scaling

**Components**:
- VPC with public and private subnets across 2 AZs (ap-southeast-2a, ap-southeast-2b)
- ALB in public subnets distributing traffic across AZs
- Auto-scaling group with instances in private subnets across 2 AZs
- NAT gateways in each AZ for internet access from private subnets

**Benefits**:
- Zero downtime during AZ failure
- Automatic traffic redistribution
- Fault isolation at AZ level

### Security Defense in Depth

**Layers**:
1. Network ACLs (subnet level)
2. Security Groups (instance/ALB level)
3. IAM roles (identity and access)
4. KMS encryption (data protection)
5. CloudWatch + CloudTrail (detection and response)

### Cost Optimization for Development

**Strategies**:
1. Use t3.micro instances (burstable, cost-effective)
2. Single NAT gateway (acceptable for development)
3. Minimum 2 instances (high availability)
4. Maximum 4 instances (cost cap)
5. 50% CPU target (avoid over-provisioning)
6. 90-day log retention (vs. 1 year in production)

---

## Integration Points

### Module Dependencies

```
VPC Module
  ↓
  ├─→ Security Group Modules (ALB, Instances)
  ├─→ ALB Module (uses public subnets)
  └─→ Auto Scaling Module (uses private subnets)
      ↓
      └─→ Target Group (from ALB module)
```

### Data Flow

```
Internet
  ↓
ALB (public subnets, 2 AZs)
  ↓
Security Group (ALB → instances)
  ↓
EC2 Instances (private subnets, 2 AZs)
  ↓
NAT Gateway → Internet (outbound)
```

### Monitoring Flow

```
EC2 Instances → CloudWatch Logs (application logs)
ALB → S3 (access logs)
All Resources → CloudWatch Metrics → CloudWatch Dashboard
CloudWatch Alarms → SNS → Email notifications
```

---

## Best Practices Applied

### From AWS Well-Architected Framework

1. **Security Pillar**:
   - Encryption at rest (EBS, S3) and in transit (HTTPS)
   - Least privilege IAM roles
   - Defense in depth (multiple security layers)
   - Detective controls (CloudTrail, VPC Flow Logs)

2. **Reliability Pillar**:
   - Multi-AZ deployment
   - Auto-scaling with health checks
   - Monitoring and alarming

3. **Performance Efficiency Pillar**:
   - Auto-scaling based on demand
   - ALB for efficient traffic distribution
   - CloudWatch for performance monitoring

4. **Cost Optimization Pillar**:
   - Right-sized instances for development (t3.micro)
   - Scale down during low demand
   - Lifecycle policies for log storage

### From Constitution

1. **Module-First Architecture**: All infrastructure via private registry modules
2. **Security-First**: Encryption, least privilege, IMDSv2 enforced
3. **Variable Management**: No hardcoded values, workspace variables for environment-specific config
4. **Testing**: Ephemeral workspace validation before dev deployment
5. **Documentation**: Comprehensive README with terraform-docs

---

## Risk Assessment

### Technical Risks

| Risk | Likelihood | Impact | Mitigation |
|------|-----------|--------|------------|
| Module version incompatibility | Low | Medium | Version constraints tested in ephemeral workspace |
| Security misconfiguration | Medium | High | Security advisor review + pre-commit hooks |
| Cost overrun | Low | Low | Maximum instance limit + CloudWatch cost alarms |
| AZ failure | Low | Medium | Multi-AZ design with auto-scaling |

### Operational Risks

| Risk | Likelihood | Impact | Mitigation |
|------|-----------|--------|------------|
| Alarm fatigue | Medium | Low | Tuned thresholds for development environment |
| Configuration drift | Low | Medium | Terraform state management + AWS Config |
| Insufficient monitoring | Low | Medium | Comprehensive CloudWatch dashboard |
| Failed deployments | Medium | Medium | Terraform validation + ephemeral testing |

---

## Success Criteria Validation

### Technical Validation

| Requirement | How Validated | Tool/Method |
|-------------|---------------|-------------|
| Multi-AZ deployment | Instances in 2 AZs | Terraform outputs + AWS Console |
| Auto-scaling functionality | Load test triggers scale up/down | CloudWatch metrics |
| Health checks working | ALB marks instances healthy/unhealthy | ALB target health UI |
| Encryption at rest | EBS volumes encrypted | AWS Config rule |
| TLS in transit | HTTPS listener active | ALB listener configuration |
| Least privilege IAM | IAM Access Analyzer shows no warnings | IAM console |

### Operational Validation

| Requirement | How Validated | Tool/Method |
|-------------|---------------|-------------|
| CloudWatch dashboard displays metrics | Visual inspection | CloudWatch console |
| Alarms trigger on failures | Simulate instance failure | CloudWatch alarms |
| Logs captured | View logs in CloudWatch Logs | CloudWatch Logs console |
| Cost within budget | Monthly cost < $50 | AWS Cost Explorer |

---

## Next Steps

1. **Phase 1: Design**
   - Create data-model.md (entity definitions)
   - Generate contracts/ (if needed for API integrations)
   - Create quickstart.md (deployment guide)

2. **Phase 2: Validation**
   - Run `/speckit.analyze` for cross-artifact consistency
   - Review plan against constitution requirements

3. **Phase 3: Implementation**
   - Generate Terraform code using selected modules
   - Configure pre-commit hooks
   - Test in ephemeral workspace
   - Deploy to sandbox workspace

---

## References

- [AWS Well-Architected Framework - Security Pillar](https://docs.aws.amazon.com/wellarchitected/latest/security-pillar/welcome.html)
- [Terraform AWS Provider Documentation](https://registry.terraform.io/providers/hashicorp/aws/latest/docs)
- [HCP Terraform Private Registry](https://app.terraform.io/hashi-demos-apj/registry/modules/private)
- [AWS Auto Scaling Best Practices](https://docs.aws.amazon.com/autoscaling/ec2/userguide/as-best-practices.html)
- [Application Load Balancer Best Practices](https://docs.aws.amazon.com/elasticloadbalancing/latest/application/introduction.html)

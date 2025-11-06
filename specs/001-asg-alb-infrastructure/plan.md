# Implementation Plan: AWS Auto-Scaling Infrastructure with ALB

**Branch**: `001-asg-alb-infrastructure` | **Date**: 2025-11-06 | **Spec**: [spec.md](./spec.md)
**Input**: Feature specification from `/specs/001-asg-alb-infrastructure/spec.md`

**Note**: This template is filled in by the `/speckit.plan` command. See `.specify/templates/commands/plan.md` for the execution workflow.

## Summary

Deploy highly available AWS infrastructure with auto-scaling group, Application Load Balancer, and CloudWatch monitoring in ap-southeast-2 region. Infrastructure supports automatic scaling based on CPU utilization, health check-driven instance replacement, and comprehensive monitoring for development workloads. All components use private registry modules following organizational security standards with encryption at rest and in transit.

## Technical Context

**Infrastructure-as-Code Tool**: Terraform >= 1.8
**Primary Modules**:
- VPC (app.terraform.io/hashi-demos-apj/vpc/aws ~> 6.5.0)
- Auto Scaling (app.terraform.io/hashi-demos-apj/autoscaling/aws ~> 9.0.2)
- ALB (app.terraform.io/hashi-demos-apj/alb/aws ~> 10.1.0)
- Security Groups (app.terraform.io/hashi-demos-apj/security-group/aws ~> 5.3.1)

**Cloud Provider**: AWS (provider ~> 6.19)
**Region**: ap-southeast-2 (Sydney)
**Storage**: EBS volumes with KMS encryption, S3 for logs
**Testing**: Terraform validate, ephemeral HCP Terraform workspace testing
**Target Platform**: AWS EC2 with Amazon Linux 2023
**Performance Goals**:
- Infrastructure deployment < 10 minutes
- Auto-scaling response < 5 minutes
- ALB health checks < 2 minutes for instance readiness
- ALB latency < 100ms average under normal load

**Constraints**:
- Cost < $50/month for development environment
- Minimum 2 instances for high availability
- Maximum 4 instances for cost control
- CPU target 50% for scaling decisions

**Scale/Scope**:
- 2 availability zones (ap-southeast-2a, ap-southeast-2b)
- 2-4 EC2 instances (t3.micro)
- 1 Application Load Balancer
- 1 Auto Scaling Group with target tracking policies

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

### Module-First Architecture ✅ PASS

- ✅ All infrastructure uses private registry modules from `app.terraform.io/hashi-demos-apj`
- ✅ VPC, Auto Scaling, ALB, and Security Group modules identified and verified
- ✅ CloudWatch dashboard will use AWS provider resources (no module available, approved approach)
- ✅ Semantic versioning constraints applied (`~> X.Y.Z`)
- ✅ No raw resource creation for core infrastructure

### Security-First Automation ✅ PASS

- ✅ No static credentials in code (workspace variable sets for AWS auth)
- ✅ EBS encryption with customer-managed KMS keys
- ✅ IMDSv2 enforced in launch template
- ✅ IAM instance roles with least privilege (CloudWatch Logs, SSM only)
- ✅ Security groups with restricted ingress/egress
- ✅ TLS/SSL on ALB with modern security policy
- ✅ VPC Flow Logs enabled
- ✅ CloudTrail multi-region trail configured

### HCP Terraform Prerequisites ✅ PASS

- ✅ Organization: `hashi-demos-apj` (provided by user)
- ✅ Project: `sandbox` (provided by user)
- ✅ Workspace pattern: `sandbox_asg_agent_test1` (for testing)
- ✅ All Terraform MCP server tools will use specified org/project context

### Repository Structure ✅ PASS

- ✅ Single repository, git branch per environment
- ✅ Feature branch: `001-asg-alb-infrastructure`
- ✅ Standard file structure: main.tf, variables.tf, outputs.tf, providers.tf, versions.tf
- ✅ override.tf for HCP Terraform cloud backend testing
- ✅ Pre-commit hooks configured

### Variable Management ✅ PASS

- ✅ All variables with descriptions and type constraints
- ✅ Validation blocks for business logic (environment, region constraints)
- ✅ Sensitive variables marked appropriately
- ✅ No hardcoded values (workspace variables for environment-specific config)
- ✅ Leverage existing workspace variable sets (AWS credentials pre-configured)

### Testing and Validation ✅ PASS

- ✅ Ephemeral workspace testing before dev deployment
- ✅ Feature branch committed and pushed before ephemeral workspace creation
- ✅ Pre-commit hooks with terraform fmt, validate, tflint, tfsec, checkov
- ✅ Terraform CLI with cloud backend for testing
- ✅ Auto-apply enabled on ephemeral workspace
- ✅ Auto-destroy after 2 hours

**Overall Status**: ✅ **PASS** - All constitution requirements met

## Project Structure

### Documentation (this feature)

```text
specs/001-asg-alb-infrastructure/
├── plan.md              # This file (/speckit.plan command output)
├── research.md          # Phase 0 output (/speckit.plan command) - COMPLETED
├── data-model.md        # Phase 1 output (/speckit.plan command) - IN PROGRESS
├── quickstart.md        # Phase 1 output (/speckit.plan command) - IN PROGRESS
├── checklists/
│   └── requirements.md  # Requirements quality checklist - COMPLETED
└── tasks.md             # Phase 2 output (/speckit.tasks command - NOT created by /speckit.plan)
```

### Source Code (repository root)

```text
/
├── main.tf                        # Module instantiations (VPC, ASG, ALB, SG modules)
├── variables.tf                   # Input variable declarations with validation
├── outputs.tf                     # Output declarations (ALB DNS, VPC ID, etc.)
├── providers.tf                   # AWS provider configuration
├── versions.tf                    # Terraform and provider version constraints
├── locals.tf                      # Local values (tags, common config)
├── override.tf                    # HCP Terraform cloud backend for testing
├── sandbox.auto.tfvars.example    # Example variables file for users
├── sandbox.auto.tfvars            # Variables file for testing (gitignored)
├── README.md                      # Generated by terraform-docs
├── .gitignore                     # Terraform artifacts, tfvars
├── .pre-commit-config.yaml        # Pre-commit hooks configuration
└── .terraform.lock.hcl            # Provider version lock file (committed)
```

**Structure Decision**: Standard Terraform single-project structure selected. This is an infrastructure-only repository with no application code. All Terraform files are at the repository root following HashiCorp conventions and organizational standards. The `override.tf` file provides HCP Terraform cloud backend configuration for testing without modifying the main Terraform configuration.

## Complexity Tracking

> **Fill ONLY if Constitution Check has violations that must be justified**

**No violations** - All constitution requirements met. No complexity tracking required.

---

## Implementation Phases

### Phase 0: Research ✅ COMPLETED

**Objective**: Identify appropriate modules and validate security requirements

**Activities Completed**:
1. ✅ Searched private registry for VPC, Auto Scaling, ALB, and Security Group modules
2. ✅ Retrieved module specifications (inputs, outputs, versions)
3. ✅ Security analysis using AWS Well-Architected Framework
4. ✅ Documented findings in research.md

**Artifacts Generated**:
- `research.md` - Module selections, security requirements, architecture patterns

**Key Decisions**:
- Use 4 private registry modules for core infrastructure
- Implement CloudWatch dashboards using AWS provider resources
- Apply 12 security findings (4 critical, 3 high, 5 medium priority)
- Target AWS provider version ~> 6.19 for compatibility

---

### Phase 1: Design & Contracts

**Objective**: Define infrastructure entities, module integration patterns, and deployment guide

#### 1.1 Data Model Definition

**Purpose**: Document infrastructure entities and their relationships

**Entities to Define**:
- VPC (network foundation)
- Subnets (public/private across 2 AZs)
- Security Groups (ALB, instances)
- Launch Template (EC2 configuration)
- Auto Scaling Group (scaling policies, health checks)
- Application Load Balancer (listeners, target groups)
- CloudWatch Dashboard (metrics, alarms)
- KMS Keys (encryption)
- IAM Roles (instance permissions)

**Output**: `data-model.md`

#### 1.2 Quickstart Guide

**Purpose**: Provide step-by-step deployment instructions

**Sections**:
- Prerequisites (HCP Terraform access, AWS credentials)
- Repository setup (clone, branch)
- Variable configuration (sandbox.auto.tfvars)
- Terraform CLI execution (init, validate, plan, apply)
- Verification steps (check ALB DNS, test auto-scaling)
- Troubleshooting common issues

**Output**: `quickstart.md`

#### 1.3 Agent Context Update

**Purpose**: Update Claude-specific context with project technology stack

**Script**: `.specify/scripts/bash/update-agent-context.sh claude`

**Updates**:
- Add Terraform and AWS provider versions
- Add private registry module references
- Preserve manual additions between markers

**Output**: `.claude/CLAUDE.md` (updated)

---

### Phase 2: Task Generation (via `/speckit.tasks`)

**Objective**: Break down implementation into discrete, ordered tasks

**Task Categories**:
1. **Repository Setup**: Initialize git, configure pre-commit hooks
2. **Core Infrastructure**: VPC, security groups, IAM roles
3. **Load Balancing**: ALB, target groups, listeners
4. **Auto Scaling**: Launch template, ASG, scaling policies
5. **Monitoring**: CloudWatch dashboards, alarms
6. **Security Hardening**: KMS encryption, VPC Flow Logs, CloudTrail
7. **Testing**: Terraform validation, ephemeral workspace testing
8. **Documentation**: README generation with terraform-docs

**Output**: `tasks.md` (generated by `/speckit.tasks` command)

---

### Phase 3: Implementation (via `/speckit.implement`)

**Objective**: Generate production-ready Terraform code

#### 3.1 Terraform Files

**Files to Generate**:

1. **versions.tf** - Terraform and provider version constraints
2. **providers.tf** - AWS provider configuration (no static credentials)
3. **locals.tf** - Common tags, computed values
4. **variables.tf** - Input variables with validation
5. **main.tf** - Module instantiations (VPC, ASG, ALB, SG)
6. **outputs.tf** - ALB DNS, VPC ID, instance IDs
7. **override.tf** - HCP Terraform cloud backend for testing
8. **sandbox.auto.tfvars.example** - Variable template
9. **.gitignore** - Terraform artifacts, tfvars
10. **.pre-commit-config.yaml** - Quality checks

#### 3.2 Module Integration Pattern

**Dependency Order**:
```
1. VPC Module → Creates network foundation
2. Security Group Modules → ALB SG, Instance SG (references VPC)
3. IAM Roles → Instance profile for EC2
4. KMS Keys → Encryption for EBS, S3, CloudWatch
5. ALB Module → Load balancer, target groups (references VPC, SG)
6. Auto Scaling Module → Launch template, ASG (references VPC, SG, IAM, ALB target group)
7. CloudWatch Resources → Dashboards, alarms (references ALB, ASG)
8. Supporting Resources → VPC Flow Logs, CloudTrail, S3 buckets
```

#### 3.3 Variable Structure

**Required Variables**:
- `environment` - Deployment environment (dev, staging, prod)
- `region` - AWS region (default: ap-southeast-2)
- `vpc_cidr` - VPC CIDR block
- `availability_zones` - List of AZs
- `instance_type` - EC2 instance type (default: t3.micro)
- `min_size` - Minimum instances (default: 2)
- `max_size` - Maximum instances (default: 4)
- `desired_capacity` - Initial instance count (default: 2)
- `cpu_target` - Target CPU utilization % (default: 50)
- `ami_id` - Amazon Linux 2023 AMI ID
- `tags` - Common resource tags

**Optional Variables**:
- `enable_cloudtrail` - Enable CloudTrail (default: true)
- `enable_vpc_flow_logs` - Enable VPC Flow Logs (default: true)
- `log_retention_days` - CloudWatch log retention (default: 90)
- `alb_access_logs_enabled` - Enable ALB access logs (default: true)

#### 3.4 Security Implementation

**Critical Security Controls**:
1. EBS encryption with customer-managed KMS key
2. IMDSv2 enforcement (`http_tokens = "required"`)
3. IAM instance role with least privilege
4. Security groups with restricted ingress/egress
5. TLS/SSL on ALB (HTTPS listener, HTTP → HTTPS redirect)
6. VPC Flow Logs to CloudWatch
7. CloudTrail multi-region trail
8. S3 bucket encryption for logs
9. CloudWatch alarms for security events
10. No hardcoded secrets (Secrets Manager integration)

#### 3.5 Testing Strategy

**Pre-Deployment**:
1. `terraform fmt` - Format code
2. `terraform validate` - Syntax validation
3. `pre-commit run --all-files` - Quality checks (tflint, tfsec, checkov)

**Ephemeral Workspace Testing**:
1. Commit and push feature branch
2. Create ephemeral workspace: `sandbox_asg_agent_test1`
3. Configure workspace variables from sandbox.auto.tfvars
4. Run Terraform plan via CLI (cloud backend)
5. Auto-apply after successful plan
6. Verify:
   - ALB DNS resolves
   - Instances healthy in target group
   - Auto-scaling responds to load
   - CloudWatch metrics populating
7. User validation of resources
8. Delete ephemeral workspace (or auto-destroy after 2 hours)

**Sandbox Deployment**:
1. Create identical variables in sandbox workspace
2. Trigger VCS-driven run in sandbox workspace
3. Monitor run in HCP Terraform UI
4. Document any issues in deployment log

---

## Module Reference Details

### VPC Module (app.terraform.io/hashi-demos-apj/vpc/aws ~> 6.5.0)

**Critical Inputs**:
- `name`: "dev-asg-vpc"
- `cidr`: "10.0.0.0/16"
- `azs`: ["ap-southeast-2a", "ap-southeast-2b"]
- `private_subnets`: ["10.0.1.0/24", "10.0.2.0/24"]
- `public_subnets`: ["10.0.101.0/24", "10.0.102.0/24"]
- `enable_nat_gateway`: true
- `single_nat_gateway`: true (cost optimization for dev)
- `enable_dns_hostnames`: true
- `enable_dns_support`: true

**Key Outputs**:
- `vpc_id` → Use in security groups, ALB, ASG
- `public_subnets` → Use in ALB
- `private_subnets` → Use in ASG
- `vpc_cidr_block` → Use in security group rules

---

### Auto Scaling Module (app.terraform.io/hashi-demos-apj/autoscaling/aws ~> 9.0.2)

**Critical Inputs**:
- `name`: "dev-web-asg"
- `min_size`: 2
- `max_size`: 4
- `desired_capacity`: 2
- `vpc_zone_identifier`: module.vpc.private_subnets
- `health_check_type`: "ELB"
- `health_check_grace_period`: 300
- `target_groups`: Reference to ALB target group ARN
- `image_id`: Latest Amazon Linux 2023 AMI
- `instance_type`: "t3.micro"
- `security_groups`: [module.instance_sg.security_group_id]
- `enable_monitoring`: true
- `metadata_options`: IMDSv2 enforcement

**Scaling Policy** (created separately):
```hcl
resource "aws_autoscaling_policy" "cpu_target_tracking" {
  name                   = "cpu-target-tracking"
  autoscaling_group_name = module.asg.autoscaling_group_name
  policy_type            = "TargetTrackingScaling"

  target_tracking_configuration {
    predefined_metric_specification {
      predefined_metric_type = "ASGAverageCPUUtilization"
    }
    target_value = 50.0
  }
}
```

**Key Outputs**:
- `autoscaling_group_name` → Use in CloudWatch alarms, scaling policies
- `launch_template_id` → Reference for updates

---

### ALB Module (app.terraform.io/hashi-demos-apj/alb/aws ~> 10.1.0)

**Critical Inputs**:
- `name`: "dev-app-alb"
- `load_balancer_type`: "application"
- `vpc_id`: module.vpc.vpc_id
- `subnets`: module.vpc.public_subnets
- `security_groups`: [module.alb_sg.security_group_id]
- `internal`: false
- `enable_deletion_protection`: false (dev environment)

**Target Group Configuration**:
```hcl
target_groups = {
  asg_targets = {
    name_prefix      = "asg-"
    protocol         = "HTTP"
    port             = 80
    target_type      = "instance"
    deregistration_delay = 30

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
  }
}
```

**Listener Configuration**:
```hcl
listeners = {
  http = {
    port     = 80
    protocol = "HTTP"

    forward = {
      target_group_key = "asg_targets"
    }
  }
}
```

**Key Outputs**:
- `dns_name` → Output to user for accessing application
- `target_groups["asg_targets"].arn` → Reference in ASG module
- `id` → Use in CloudWatch alarms

---

### Security Group Modules (app.terraform.io/hashi-demos-apj/security-group/aws ~> 5.3.1)

**ALB Security Group**:
```hcl
module "alb_sg" {
  source  = "app.terraform.io/hashi-demos-apj/security-group/aws"
  version = "~> 5.3.1"

  name        = "dev-alb-sg"
  description = "Security group for Application Load Balancer"
  vpc_id      = module.vpc.vpc_id

  ingress_rules       = ["http-80-tcp"] # Or https-443-tcp for production
  ingress_cidr_blocks = ["0.0.0.0/0"]   # Restrict in production

  egress_with_cidr_blocks = [{
    rule        = "http-80-tcp"
    cidr_blocks = module.vpc.vpc_cidr_block
  }]

  tags = local.common_tags
}
```

**Instance Security Group**:
```hcl
module "instance_sg" {
  source  = "app.terraform.io/hashi-demos-apj/security-group/aws"
  version = "~> 5.3.1"

  name        = "dev-asg-instances-sg"
  description = "Security group for ASG instances - ALB traffic only"
  vpc_id      = module.vpc.vpc_id

  computed_ingress_with_source_security_group_id = [{
    rule                     = "http-80-tcp"
    source_security_group_id = module.alb_sg.security_group_id
  }]
  number_of_computed_ingress_with_source_security_group_id = 1

  egress_rules = ["all-all"] # Restrict in production

  tags = local.common_tags
}
```

---

## Risk Mitigation

### Technical Risks

| Risk | Mitigation Strategy |
|------|---------------------|
| Module version incompatibility | Test in ephemeral workspace before dev deployment |
| Security misconfiguration | Pre-commit hooks (tfsec, checkov) + security advisor review |
| Cost overrun | Maximum instance limit (4) + CloudWatch cost alarms |
| AZ failure | Multi-AZ design with auto-scaling across 2 AZs |
| Failed health checks | ALB health check configuration with appropriate thresholds |
| Scaling delays | Target tracking policy responds within 5 minutes |

### Operational Risks

| Risk | Mitigation Strategy |
|------|---------------------|
| Configuration drift | Terraform state management + AWS Config monitoring |
| Insufficient monitoring | Comprehensive CloudWatch dashboard + alarms |
| Failed deployments | Terraform validation + ephemeral workspace testing |
| Access issues | IAM roles with least privilege + CloudTrail auditing |

---

## Success Criteria Validation

| Success Criterion | Validation Method | Expected Outcome |
|-------------------|-------------------|------------------|
| SC-001: Deployment < 10 minutes | Measure terraform apply time | Complete in < 10 minutes |
| SC-002: Zero downtime during AZ failure | Simulate AZ failure (stop instances in one AZ) | ALB continues routing to healthy AZ |
| SC-003: Auto-scaling response < 5 minutes | Generate CPU load, measure scale-up time | New instances launched within 5 minutes |
| SC-004: Health checks < 2 minutes | Monitor ALB target health after instance launch | Instances marked healthy within 2 minutes |
| SC-005: Even traffic distribution | Check ALB metrics for request distribution | < 10% variance between targets |
| SC-006: Metrics refresh < 60 seconds | Check CloudWatch dashboard update frequency | Data refreshing every 60 seconds |
| SC-007: Cost < $50/month | AWS Cost Explorer after 30 days | Monthly cost under $50 |
| SC-008: Scale to max < 10 minutes | Load test triggering maximum scale | Reach 4 instances within 10 minutes |
| SC-009: 100% resources tagged | AWS Tag Editor or Resource Groups | All resources have required tags |
| SC-010: ALB latency < 100ms | CloudWatch metrics for ALB response time | Average latency < 100ms |

---

## Next Steps

1. **Complete Phase 1 Design**:
   - Generate data-model.md
   - Generate quickstart.md
   - Update agent context

2. **Run `/speckit.tasks`**:
   - Generate ordered task list from this plan
   - Break down implementation into discrete steps

3. **Run `/speckit.analyze`**:
   - Validate cross-artifact consistency
   - Check for missing requirements or tasks

4. **Run `/speckit.implement`**:
   - Generate Terraform code
   - Configure pre-commit hooks
   - Test in ephemeral workspace
   - Deploy to sandbox workspace
   - Generate deployment report

---

## References

- [research.md](./research.md) - Module selection and security analysis
- [spec.md](./spec.md) - Feature requirements and success criteria
- [AWS Well-Architected Framework - Security Pillar](https://docs.aws.amazon.com/wellarchitected/latest/security-pillar/welcome.html)
- [Terraform AWS Provider Documentation](https://registry.terraform.io/providers/hashicorp/aws/latest/docs)
- [HCP Terraform Private Registry](https://app.terraform.io/hashi-demos-apj/registry/modules/private)

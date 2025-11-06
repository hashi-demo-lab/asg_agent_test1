# Tasks: AWS Auto-Scaling Infrastructure with ALB

**Input**: Design documents from `/specs/001-asg-alb-infrastructure/`
**Prerequisites**: plan.md (required), spec.md (required for user stories), research.md, data-model.md, quickstart.md

**Tests**: Not requested in feature specification - tasks focus on infrastructure provisioning and validation

**Organization**: Tasks are grouped by user story to enable independent implementation and testing of each infrastructure component.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: Can run in parallel (different files, no dependencies)
- **[Story]**: Which user story this task belongs to (e.g., US1, US2, US3)
- Include exact file paths in descriptions

## Path Conventions

- **Terraform project**: All `.tf` files at repository root
- Configuration files: `.pre-commit-config.yaml`, `.gitignore` at repository root
- Documentation: `README.md` at repository root
- Testing: HCP Terraform ephemeral workspace

---

## Phase 1: Setup (Shared Infrastructure)

**Purpose**: Repository initialization and Terraform project structure

- [ ] T001 Create `.gitignore` file excluding `.terraform/`, `*.tfstate`, `*.tfstate.backup`, `.terraform.lock.hcl`, `*.tfvars` (except examples)
- [ ] T002 Create `versions.tf` with Terraform >= 1.8 requirement and AWS provider ~> 6.19 constraints
- [ ] T003 [P] Create `providers.tf` with AWS provider configuration (region from variable, no static credentials)
- [ ] T004 [P] Create `locals.tf` with common tags map (environment, project, managed_by, owner, cost_center)
- [ ] T005 Install pre-commit framework if not present: `pip install pre-commit` or package manager equivalent
- [ ] T006 Create `.pre-commit-config.yaml` with terraform_fmt, terraform_docs, terraform_validate, tflint, tfsec, checkov hooks
- [ ] T007 Install pre-commit hooks: `pre-commit install`
- [ ] T008 Create `override.tf` with HCP Terraform cloud backend configuration (organization: hashi-demos-apj, workspace: sandbox_asg_agent_test1, project: sandbox)
- [ ] T009 [P] Create `sandbox.auto.tfvars.example` with all required variables and example values
- [ ] T010 Initialize Terraform: `terraform init` to download providers and configure backend

---

## Phase 2: Foundational (Blocking Prerequisites)

**Purpose**: Core infrastructure that MUST be complete before ANY user story can be implemented

**⚠️ CRITICAL**: No user story work can begin until this phase is complete

- [ ] T011 Create `variables.tf` with all input variable declarations (environment, region, vpc_cidr, availability_zones, instance_type, min_size, max_size, desired_capacity, cpu_target, ami_id, tags)
- [ ] T012 Add variable validation blocks to `variables.tf` (environment must be dev/staging/prod, region must be ap-southeast-2, min_size >= 2, max_size >= min_size)
- [ ] T013 Create VPC module instantiation in `main.tf` using app.terraform.io/hashi-demos-apj/vpc/aws ~> 6.5.0 (name, cidr, azs, private_subnets, public_subnets, enable_nat_gateway, single_nat_gateway, enable_dns_hostnames, enable_dns_support, tags)
- [ ] T014 [P] Create KMS key resource for EBS encryption in `main.tf` (description, deletion_window_in_days=7, enable_key_rotation=true, tags)
- [ ] T015 [P] Create KMS key policy for EBS encryption allowing EC2 and Auto Scaling services in `main.tf`
- [ ] T016 [P] Create KMS key alias for EBS encryption in `main.tf` (alias/dev-ebs-encryption)
- [ ] T017 [P] Create IAM role for EC2 instances in `main.tf` (assume role policy for ec2.amazonaws.com service)
- [ ] T018 Create IAM role policy for CloudWatch Logs in `main.tf` (CreateLogGroup, CreateLogStream, PutLogEvents for /aws/ec2/dev-* log groups)
- [ ] T019 Attach AWS managed policy AmazonSSMManagedInstanceCore to IAM role in `main.tf` for Systems Manager access
- [ ] T020 Create IAM instance profile in `main.tf` referencing the IAM role for EC2 instances
- [ ] T021 [P] Create ALB security group module in `main.tf` using app.terraform.io/hashi-demos-apj/security-group/aws ~> 5.3.1 (name: dev-alb-sg, ingress_rules: http-80-tcp, ingress_cidr_blocks: 0.0.0.0/0, egress to VPC CIDR)
- [ ] T022 [P] Create instance security group module in `main.tf` using app.terraform.io/hashi-demos-apj/security-group/aws ~> 5.3.1 (name: dev-asg-instances-sg, computed_ingress from ALB SG only, egress: all-all)

**Checkpoint**: Foundation ready - user story implementation can now begin in parallel

---

## Phase 3: User Story 1 - Deploy Scalable Web Application Infrastructure (Priority: P1) 🎯 MVP

**Goal**: Deploy highly available infrastructure with ALB distributing traffic across EC2 instances in multiple availability zones with auto-scaling capability

**Independent Test**: Verify Terraform apply completes, ALB DNS resolves, instances are healthy in target group, and traffic reaches instances via ALB

### Implementation for User Story 1

- [ ] T023 [US1] Create ALB module instantiation in `main.tf` using app.terraform.io/hashi-demos-apj/alb/aws ~> 10.1.0 (name, load_balancer_type: application, vpc_id, subnets: public, security_groups, internal: false, enable_deletion_protection: false)
- [ ] T024 [US1] Configure ALB target group in ALB module (name_prefix: asg-, protocol: HTTP, port: 80, target_type: instance, vpc_id, deregistration_delay: 30)
- [ ] T025 [US1] Configure ALB health check in target group (enabled: true, healthy_threshold: 3, interval: 30, path: /, protocol: HTTP, timeout: 5, unhealthy_threshold: 2, matcher: 200)
- [ ] T026 [US1] Configure ALB listener in ALB module (port: 80, protocol: HTTP, default_action: forward to target group)
- [ ] T027 [US1] Create launch template in Auto Scaling module instantiation (image_id from variable, instance_type, iam_instance_profile, security_groups, enable_monitoring: true)
- [ ] T028 [US1] Configure launch template block device mappings with EBS encryption (device_name: /dev/xvda, volume_size: 20, volume_type: gp3, encrypted: true, kms_key_id, delete_on_termination: true)
- [ ] T029 [US1] Configure launch template metadata_options for IMDSv2 (http_endpoint: enabled, http_tokens: required, http_put_response_hop_limit: 1, instance_metadata_tags: enabled)
- [ ] T030 [US1] Add launch template user data script for web server initialization (install httpd/nginx, start service, create index.html with instance ID)
- [ ] T031 [US1] Create Auto Scaling Group module instantiation in `main.tf` using app.terraform.io/hashi-demos-apj/autoscaling/aws ~> 9.0.2 (name, min_size, max_size, desired_capacity, vpc_zone_identifier: private_subnets, health_check_type: ELB, health_check_grace_period: 300)
- [ ] T032 [US1] Configure Auto Scaling Group target group attachment (target_group_arns from ALB module)
- [ ] T033 [US1] Create `outputs.tf` with ALB DNS name, VPC ID, Auto Scaling Group name, target group ARN outputs
- [ ] T034 [US1] Run `terraform validate` to verify configuration syntax
- [ ] T035 [US1] Run `terraform fmt -recursive` to format all Terraform files
- [ ] T036 [US1] Run `pre-commit run --all-files` to execute all quality checks (tflint, tfsec, checkov)
- [ ] T037 [US1] Create `sandbox.auto.tfvars` with actual variable values for testing (environment: development, region: ap-southeast-2, vpc_cidr: 10.0.0.0/16, azs, instance_type: t3.micro, ami_id, min/max/desired sizes, tags)
- [ ] T038 [US1] Commit feature branch code and push to remote Git repository
- [ ] T039 [US1] Run `terraform plan` via Terraform CLI with cloud backend to generate execution plan
- [ ] T040 [US1] Review Terraform plan output for resource count (~25-30 resources), security controls (encryption, IMDSv2, security groups), and cost implications
- [ ] T041 [US1] Run `terraform apply` to deploy infrastructure to HCP Terraform workspace
- [ ] T042 [US1] Monitor Terraform apply progress (VPC → Security → IAM → ALB → ASG phases, ~10-15 minutes total)
- [ ] T043 [US1] Wait for instances to pass health checks (~2-5 minutes after apply completes)
- [ ] T044 [US1] Verify ALB DNS resolution and HTTP connectivity using `curl http://<alb-dns-name>`
- [ ] T045 [US1] Verify target health shows all instances as "healthy" in AWS Console or via `aws elbv2 describe-target-health`
- [ ] T046 [US1] Verify Auto Scaling Group has correct instance count (min: 2) across 2 availability zones

**Checkpoint**: At this point, User Story 1 should be fully functional - ALB distributing traffic to healthy instances across multiple AZs

---

## Phase 4: User Story 2 - Automatic Scaling Based on Metrics (Priority: P2)

**Goal**: Enable automatic scaling up when demand increases (CPU > 50%) and scaling down when demand decreases (CPU < 50%) to optimize costs

**Independent Test**: Generate CPU load on instances, verify Auto Scaling Group increases instance count, then verify scale-down when load subsides

### Implementation for User Story 2

- [ ] T047 [P] [US2] Create target tracking scaling policy resource in `main.tf` (name: cpu-target-tracking, autoscaling_group_name from ASG module, policy_type: TargetTrackingScaling)
- [ ] T048 [US2] Configure target tracking policy with predefined metric (predefined_metric_type: ASGAverageCPUUtilization, target_value: 50.0 from cpu_target variable)
- [ ] T049 [US2] Add scaling policy ARN to `outputs.tf` for reference
- [ ] T050 [US2] Run `terraform plan` to review scaling policy changes
- [ ] T051 [US2] Run `terraform apply` to deploy scaling policy
- [ ] T052 [US2] Verify scaling policy is active in AWS Console or via `aws autoscaling describe-policies`
- [ ] T053 [US2] Test scale-up: SSH into instance via SSM (`aws ssm start-session`) and generate CPU load using `stress-ng --cpu 4 --timeout 300s`
- [ ] T054 [US2] Monitor Auto Scaling Group size increase from 2 to 3+ instances within 5 minutes
- [ ] T055 [US2] Verify new instances pass health checks and register with ALB target group
- [ ] T056 [US2] Test scale-down: Stop CPU load and verify Auto Scaling Group scales down to minimum (2 instances) after cooldown period
- [ ] T057 [US2] Verify ALB continues distributing traffic during scaling events with no errors

**Checkpoint**: At this point, User Stories 1 AND 2 should both work - infrastructure scales automatically based on CPU utilization

---

## Phase 5: User Story 3 - Monitor Infrastructure Health and Performance (Priority: P3)

**Goal**: Provide comprehensive monitoring dashboards displaying ALB metrics, auto-scaling activity, and instance health for quick issue identification

**Independent Test**: Access CloudWatch dashboard and verify all key metrics (ALB performance, ASG activity, instance health) are visible and updating in real-time

### Implementation for User Story 3

- [ ] T058 [P] [US3] Create CloudWatch Log Group for VPC Flow Logs in `main.tf` (name: /aws/vpc/flowlogs/dev, retention_in_days from variable, kms_key_id for encryption)
- [ ] T059 [P] [US3] Create IAM role for VPC Flow Logs in `main.tf` (assume role policy for vpc-flow-logs.amazonaws.com service)
- [ ] T060 [US3] Create IAM role policy for VPC Flow Logs to write to CloudWatch Logs in `main.tf`
- [ ] T061 [US3] Create VPC Flow Log resource in `main.tf` (iam_role_arn, log_destination: CloudWatch Log Group ARN, traffic_type: ALL, vpc_id from VPC module)
- [ ] T062 [P] [US3] Create SNS topic for CloudWatch alarms in `main.tf` (name: dev-security-alerts, kms_master_key_id for encryption)
- [ ] T063 [US3] Create SNS topic subscription for email notifications in `main.tf` (protocol: email, endpoint from variable or hardcoded for dev)
- [ ] T064 [P] [US3] Create CloudWatch alarm for unhealthy targets in `main.tf` (alarm_name: dev-alb-unhealthy-targets, metric: UnHealthyHostCount, threshold: > 1, alarm_actions: SNS topic ARN)
- [ ] T065 [P] [US3] Create CloudWatch alarm for HTTP 5xx errors in `main.tf` (alarm_name: dev-alb-http-5xx-errors, metric: HTTPCode_Target_5XX_Count, threshold: > 50 per 5 minutes, alarm_actions: SNS topic ARN)
- [ ] T066 [P] [US3] Create CloudWatch alarm for Auto Scaling Group below minimum in `main.tf` (alarm_name: dev-asg-below-min-size, metric: GroupInServiceInstances, threshold: < 2, alarm_actions: SNS topic ARN)
- [ ] T067 [US3] Create CloudWatch dashboard resource in `main.tf` (dashboard_name: dev-asg-alb-monitoring, dashboard_body with JSON configuration)
- [ ] T068 [US3] Add ALB metrics widget to dashboard JSON (RequestCount, TargetResponseTime, HealthyHostCount, UnHealthyHostCount, HTTPCode_Target_5XX_Count)
- [ ] T069 [US3] Add Auto Scaling metrics widget to dashboard JSON (GroupInServiceInstances, GroupPendingInstances, GroupTerminatingInstances)
- [ ] T070 [US3] Add EC2 metrics widget to dashboard JSON (CPUUtilization, NetworkIn, NetworkOut)
- [ ] T071 [US3] Run `terraform plan` to review monitoring resource changes
- [ ] T072 [US3] Run `terraform apply` to deploy monitoring infrastructure
- [ ] T073 [US3] Navigate to CloudWatch Console → Dashboards and locate dev-asg-alb-monitoring dashboard
- [ ] T074 [US3] Verify all widgets display metrics and data is updating every 60 seconds
- [ ] T075 [US3] Verify VPC Flow Logs are capturing traffic in CloudWatch Logs (check /aws/vpc/flowlogs/dev log group)
- [ ] T076 [US3] Test CloudWatch alarms by simulating failure (stop an instance, verify unhealthy target alarm triggers)
- [ ] T077 [US3] Verify SNS email notification is received when alarm triggers

**Checkpoint**: All user stories should now be independently functional - full monitoring visibility is available

---

## Phase 6: Polish & Cross-Cutting Concerns

**Purpose**: Documentation, security hardening, and final validation

- [ ] T078 [P] Create `README.md` with project overview, prerequisites, quick start guide, and architecture diagram using terraform-docs
- [ ] T079 Run `terraform-docs markdown table --output-file README.md --output-mode inject .` to generate module documentation
- [ ] T080 [P] Create S3 bucket for ALB access logs in `main.tf` (bucket_prefix: dev-alb-access-logs-, encryption: SSE-KMS, block public access, versioning, lifecycle policy)
- [ ] T081 Create S3 bucket policy for ALB access logs in `main.tf` (allow ALB service account to PutObject, deny insecure transport)
- [ ] T082 Enable ALB access logs in ALB module configuration (access_logs bucket, prefix: alb-logs, enabled: true)
- [ ] T083 [P] Create KMS key for CloudWatch Logs encryption in `main.tf` (description, deletion_window_in_days, enable_key_rotation, key policy)
- [ ] T084 [P] Create CloudTrail S3 bucket in `main.tf` if enable_cloudtrail variable is true (bucket_prefix: dev-cloudtrail-logs-, encryption, block public access, versioning)
- [ ] T085 Create CloudTrail S3 bucket policy in `main.tf` (allow CloudTrail service to GetBucketAcl and PutObject)
- [ ] T086 Create CloudWatch Log Group for CloudTrail in `main.tf` (name: /aws/cloudtrail/dev, retention_in_days, kms_key_id)
- [ ] T087 Create IAM role for CloudTrail to CloudWatch Logs in `main.tf` (assume role policy for cloudtrail.amazonaws.com)
- [ ] T088 Create IAM role policy for CloudTrail CloudWatch Logs in `main.tf` (CreateLogStream, PutLogEvents permissions)
- [ ] T089 Create CloudTrail multi-region trail in `main.tf` (name: dev-multi-region-trail, s3_bucket_name, include_global_service_events: true, is_multi_region_trail: true, enable_log_file_validation: true, cloud_watch_logs_group_arn, cloud_watch_logs_role_arn)
- [ ] T090 Add CloudTrail event selector for S3 and management events in `main.tf`
- [ ] T091 Run final `terraform validate` to ensure all resources are correctly configured
- [ ] T092 Run final `terraform fmt -recursive` to format any new or modified files
- [ ] T093 Run final `pre-commit run --all-files` to execute all security and quality checks
- [ ] T094 Review tfsec output and address any HIGH or CRITICAL findings
- [ ] T095 Review checkov output and address any CRITICAL or HIGH severity policy violations
- [ ] T096 Run `terraform plan` to review final state with all security hardening in place
- [ ] T097 Run `terraform apply` to deploy security hardening (S3 buckets, CloudTrail, enhanced KMS)
- [ ] T098 Verify CloudTrail is logging API calls in CloudWatch Logs (/aws/cloudtrail/dev)
- [ ] T099 Verify ALB access logs are being written to S3 bucket
- [ ] T100 Follow quickstart.md deployment guide to validate all steps work correctly
- [ ] T101 Document any deployment issues or gotchas in quickstart.md troubleshooting section
- [ ] T102 Create deployment validation checklist: VPC exists, subnets created, security groups configured, ALB operational, instances healthy, scaling works, monitoring dashboards populated, logs flowing
- [ ] T103 Commit all final changes to feature branch
- [ ] T104 Push feature branch to remote repository
- [ ] T105 Create pull request from feature branch to main branch with description, testing notes, and deployment instructions

---

## Dependencies & Execution Order

### Phase Dependencies

- **Setup (Phase 1)**: No dependencies - can start immediately
- **Foundational (Phase 2)**: Depends on Setup completion - BLOCKS all user stories
- **User Stories (Phase 3-5)**: All depend on Foundational phase completion
  - User Story 1 (P1): Can start after Foundational - No dependencies on other stories
  - User Story 2 (P2): Depends on User Story 1 (needs ASG to exist before adding scaling policies)
  - User Story 3 (P3): Depends on User Story 1 (needs ALB and ASG to monitor)
- **Polish (Phase 6)**: Depends on all user stories being complete

### User Story Dependencies

- **User Story 1 (P1)**: Can start after Foundational (Phase 2) - Core infrastructure deployment
- **User Story 2 (P2)**: Depends on User Story 1 completion - Adds scaling policies to existing ASG
- **User Story 3 (P3)**: Depends on User Story 1 completion - Monitors existing infrastructure (can run in parallel with US2)

### Within Each User Story

- **User Story 1**: Sequential execution required for module dependencies (VPC → Security Groups → IAM → ALB → ASG)
- **User Story 2**: Single resource (scaling policy) depends on ASG from US1
- **User Story 3**: Parallel execution possible for most tasks (CloudWatch alarms, dashboard, VPC Flow Logs can be created independently)

### Parallel Opportunities

- **Phase 1 Setup**: Tasks T003-T004, T009 marked [P] can run in parallel
- **Phase 2 Foundational**: Tasks T014-T016 (KMS), T017-T020 (IAM), T021-T022 (Security Groups) marked [P] can run in parallel once variables are defined
- **Phase 5 User Story 3**: Tasks T058-T061 (VPC Flow Logs), T062-T063 (SNS), T064-T066 (CloudWatch Alarms) marked [P] can run in parallel
- **Phase 6 Polish**: Tasks T078, T080-T081, T083, T084-T085 marked [P] can run in parallel

---

## Parallel Example: Phase 2 Foundational

```bash
# Launch KMS, IAM, and Security Group tasks together after variables are defined:
Task: "Create KMS key resource for EBS encryption in main.tf"
Task: "Create KMS key policy for EBS encryption allowing EC2 and Auto Scaling services in main.tf"
Task: "Create KMS key alias for EBS encryption in main.tf"
Task: "Create IAM role for EC2 instances in main.tf"
Task: "Create ALB security group module in main.tf"
Task: "Create instance security group module in main.tf"
```

## Parallel Example: Phase 5 User Story 3

```bash
# Launch monitoring components together:
Task: "Create CloudWatch Log Group for VPC Flow Logs in main.tf"
Task: "Create IAM role for VPC Flow Logs in main.tf"
Task: "Create SNS topic for CloudWatch alarms in main.tf"
Task: "Create CloudWatch alarm for unhealthy targets in main.tf"
Task: "Create CloudWatch alarm for HTTP 5xx errors in main.tf"
Task: "Create CloudWatch alarm for Auto Scaling Group below minimum in main.tf"
```

---

## Implementation Strategy

### MVP First (User Story 1 Only)

1. Complete Phase 1: Setup (T001-T010)
2. Complete Phase 2: Foundational (T011-T022) - CRITICAL foundation
3. Complete Phase 3: User Story 1 (T023-T046) - Core infrastructure
4. **STOP and VALIDATE**: Test infrastructure independently
   - Verify ALB DNS resolves and responds
   - Verify instances are healthy in target group
   - Verify traffic distribution across AZs
   - Verify high availability (stop instance in one AZ, confirm traffic continues)
5. Demo/validate with stakeholders before proceeding

### Incremental Delivery

1. **Foundation**: Complete Setup + Foundational → Repository and base infrastructure ready
2. **MVP (US1)**: Add User Story 1 → Test independently → **Deploy-ready infrastructure!**
3. **Auto-Scaling (US2)**: Add User Story 2 → Test scaling behavior → **Cost-optimized infrastructure!**
4. **Monitoring (US3)**: Add User Story 3 → Test dashboards and alarms → **Observable infrastructure!**
5. **Production-Ready (Polish)**: Add Phase 6 → Security hardening and documentation → **Enterprise-grade infrastructure!**

### Sequential Team Strategy

With a single DevOps engineer or small team:

1. Complete Setup + Foundational (1-2 hours)
2. Complete User Story 1 (3-4 hours including testing)
3. Validate User Story 1 independently
4. Complete User Story 2 (1 hour including testing)
5. Complete User Story 3 (2-3 hours including testing)
6. Complete Polish phase (2-3 hours)
7. Total estimated time: 1-2 days for complete implementation

### Parallel Team Strategy

With multiple infrastructure engineers (requires coordination):

1. Team completes Setup + Foundational together (1-2 hours)
2. Once Foundational is done:
   - Engineer A: User Story 1 (blocking - must complete first)
3. After US1 completes:
   - Engineer B: User Story 2 (depends on US1 ASG)
   - Engineer C: User Story 3 (depends on US1 infrastructure, can run parallel with US2)
4. Team completes Polish phase together

**Note**: Due to infrastructure dependencies (US2 and US3 both depend on US1), parallel execution is limited. Sequential execution in priority order (P1 → P2 → P3) is recommended.

---

## Notes

- [P] tasks = different files/resources, no dependencies, can execute in parallel
- [Story] label maps task to specific user story for traceability
- User Story 2 depends on User Story 1 (scaling policies require ASG)
- User Story 3 depends on User Story 1 (monitoring requires infrastructure to monitor)
- No test tasks included (not requested in feature specification)
- Focus on infrastructure validation via Terraform plan/apply and AWS Console verification
- Security hardening integrated throughout (encryption, IMDSv2, least privilege IAM)
- Cost optimization built-in (t3.micro, single NAT gateway, 90-day retention for dev)
- All tasks include specific file paths for Terraform resources
- Terraform CLI with cloud backend used for testing (not HCP Terraform VCS workflow during development)
- Commit after logical groups of tasks (per phase or checkpoint)
- Stop at checkpoints to validate each user story independently before proceeding

---

## Task Count Summary

- **Total Tasks**: 105
- **Phase 1 (Setup)**: 10 tasks
- **Phase 2 (Foundational)**: 12 tasks
- **Phase 3 (User Story 1 - MVP)**: 24 tasks
- **Phase 4 (User Story 2)**: 11 tasks
- **Phase 5 (User Story 3)**: 20 tasks
- **Phase 6 (Polish)**: 28 tasks

**Parallel Opportunities**: 26 tasks marked [P] can potentially execute in parallel with other tasks in their phase

**Suggested MVP Scope**: Phases 1-3 (Tasks T001-T046) deliver fully functional highly available infrastructure - approximately 6-8 hours of work

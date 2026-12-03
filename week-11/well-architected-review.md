# AWS Well-Architected Review — PropertyLite

Date: December 3, 2026
Region: us-east-1
Environment: Training

## Objective

Evaluate the PropertyLite cloud architecture against
the six pillars of the AWS Well-Architected Framework
and identify potential improvements.

## 1. Operational Excellence

### Implemented
- Infrastructure provisioning using Terraform.
- Application monitoring using CloudWatch.
- Centralized application logging.
- CPU utilization dashboard.
- Automated alarm notifications using SNS.
- Documented deployment and cleanup procedures.

### Recommendations
- Automate infrastructure deployment and validation.
- Establish incident response runbooks.
- Configure additional application-level monitoring.

## 2. Security

### Implemented
- IAM execution role for ECS tasks.
- Security groups controlling network access.
- Dedicated VPC and subnet configuration.
- Container images stored in Amazon ECR.

### Recommendations
- Deploy ECS tasks in private subnets for production.
- Restrict inbound access through an Application Load Balancer.
- Enable HTTPS using AWS Certificate Manager.
- Apply least-privilege IAM permissions.
- Enable ECR vulnerability scanning.

## 3. Reliability

### Implemented
- ECS Fargate managed container orchestration.
- Application health endpoint.
- CloudWatch CPU monitoring and alarms.
- Verified alarm triggering and recovery.

### Recommendations
- Run multiple ECS tasks across Availability Zones.
- Implement Application Load Balancer health checks.
- Configure ECS Service Auto Scaling.
- Establish backup and disaster recovery procedures.

## 4. Performance Efficiency

### Implemented
- Lightweight Python Docker container.
- ECS Fargate compute configuration.
- CPU utilization monitoring.
- Application load testing.

### Recommendations
- Monitor memory utilization and response latency.
- Right-size CPU and memory allocations.
- Configure scaling based on workload demand.
- Evaluate application performance under concurrent requests.

## 5. Cost Optimization

### Implemented
- Avoided NAT Gateway charges in the training environment.
- Used appropriately sized Fargate resources.
- Reviewed AWS spending using Cost Explorer.
- Investigated retained RDS backup storage.
- Removed all Week 11 training resources after testing.

### Findings
- Total reported cost: $0.13.
- Amazon RDS: $0.10.
- Amazon ECS: $0.02.
- Amazon VPC: $0.01.
- Retained RDS snapshot identified for further review.
- Trusted Advisor checks limited by AWS Support plan.

### Recommendations
- Review unused database snapshots.
- Configure CloudWatch log retention policies.
- Configure ECR image lifecycle policies.
- Continue monitoring AWS Budgets and Cost Explorer.
- Remove temporary resources after completing labs.

No realized cost savings are claimed.

## 6. Sustainability

### Implemented
- Used managed serverless container infrastructure.
- Removed temporary resources after testing.
- Avoided unnecessary infrastructure components.

### Recommendations
- Right-size resources according to actual demand.
- Scale compute resources based on workload requirements.
- Reduce unnecessary data storage and retention.
- Improve application and container efficiency.

## Resource Cleanup

Successfully destroyed all 24 Terraform-managed resources.

Manually deleted:
- CloudWatch CPU alarm.
- CloudWatch dashboard.
- SNS topic and associated subscriptions.
- ECR repository and stored container images.

Verified:
- Empty Terraform state.
- No ECS clusters remaining in the region.
- Week 11 VPC removed.
- CloudWatch alarm removed.
- CloudWatch dashboard removed.
- SNS topic removed.
- ECR repository removed.

The earlier training VPC and RDS snapshot were
intentionally retained.

## Conclusion

The PropertyLite training architecture demonstrated
infrastructure automation, container orchestration,
application monitoring, alarm management, cost analysis,
and resource lifecycle management.

Additional security, reliability, scalability, and
performance improvements are recommended before
production deployment.

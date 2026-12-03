# Week 11 — Monitoring, Observability & Cost Optimization

## Objective

Implement application monitoring, configure CloudWatch alarms,
validate application behavior under load, and investigate AWS
resource costs and optimization opportunities.

## AWS Services and Tools Used

- Amazon ECS Fargate
- Amazon ECR
- Amazon CloudWatch
- AWS Cost Explorer
- AWS Trusted Advisor
- Amazon RDS
- AWS IAM
- AWS VPC
- Terraform
- Docker
- AWS CLI

## 1. Infrastructure Deployment

Reused the Week 10 Terraform configuration to deploy
the PropertyLite application infrastructure.

- Terraform initialization and validation completed.
- Terraform plan generated successfully.
- 24 infrastructure resources provisioned.
- NAT Gateway disabled to minimize training costs.
- ECS tasks deployed in public subnets with public IPs.
- Docker image built and pushed to Amazon ECR.

## 2. Application Verification

Verified that the ECS service was active and stable.

- Desired task count: 1
- Running task count: 1
- Pending task count: 0
- Application port: 8080

Validated the following endpoints:

- GET /health
- GET /properties

Both endpoints returned successful responses.

## 3. CloudWatch Logs

Verified application startup logs and incoming HTTP
requests through the /ecs/property-api log group.

Confirmed successful HTTP 200 responses for both endpoints.

## 4. CloudWatch Dashboard

Created a dashboard named training-dashboard.

Configuration:

- Namespace: AWS/ECS
- Metric: CPUUtilization
- Cluster: training-cluster
- Service: property-api-service
- Statistic: Average
- Period: 60 seconds
- Region: us-east-1

The dashboard configuration is stored in dashboard.json.

## 5. CloudWatch Alarm

Created a CPU utilization alarm named high-cpu-property-api.

The alarm configuration is stored in alarm.json.

Verified alarm state transitions during load testing.

## 6. Load Testing and Alarm Recovery

Generated repeated HTTP requests against the PropertyLite
/properties endpoint.

CPU utilization increased from approximately 0% to nearly
100% during sustained load.

After stopping the load test, CPU utilization returned
to approximately 0%.

### Alarm State Transitions

All timestamps are in Central Standard Time (CST).

| Event | Time |
|---|---|
| INSUFFICIENT_DATA to OK | 15:14:39 |
| OK to ALARM | 15:26:39 |
| ALARM to OK | 15:40:39 |

The alarm remained in the ALARM state for approximately
14 minutes.

Successfully demonstrated monitoring, alarm triggering,
and recovery using actual application traffic.

## 7. Cost Explorer Analysis

Analyzed AWS service costs for November 26 through
December 2, 2026.

| Service | Reported Cost |
|---|---:|
| Amazon RDS | $0.10 |
| Amazon ECS | $0.02 |
| Amazon VPC | $0.01 |
| Other services (rounded) | $0.00 |
| Total | $0.13 |

Recent billing data may be estimated and subject to change.

## 8. Trusted Advisor Investigation

Reviewed the Trusted Advisor Cost Optimization section.

Advanced cost optimization checks were restricted by
the current AWS Support plan.

Continued the investigation manually using Cost Explorer
and AWS CLI commands.

## 9. RDS Cost Optimization Investigation

Identified a retained manual RDS snapshot:

- Snapshot: training-db-snapshot
- Database: training-db
- Engine: MySQL
- Allocated storage: 20 GiB
- Status: available
- Created: October 14, 2026

No active RDS database instances were found in us-east-1.

Cost Explorer identified RDS backup usage as a potential
cost optimization opportunity.

The snapshot was retained pending verification of future
lab requirements.

No realized cost savings are claimed.

## 10. Cost Optimization Recommendations

- Review retained database snapshots.
- Remove unused resources when no longer required.
- Avoid unnecessary NAT Gateway charges in training environments.
- Configure appropriate CloudWatch log retention.
- Review ECR image lifecycle policies.
- Monitor AWS spending regularly.
- Use Terraform to manage infrastructure cleanup.

## 11. Deliverables

- dashboard.json
- alarm.json
- cost-optimization-report.md
- terraform/
- screenshots/
- README.md

## 12. Key Learnings

- CloudWatch metrics and application logs.
- Dashboard creation using JSON and AWS CLI.
- Metric-based alarm configuration.
- Application load testing and CPU monitoring.
- Alarm state transitions and recovery.
- AWS billing and service-level cost analysis.
- Identifying retained resources and potential unnecessary costs.
- Cost-conscious infrastructure deployment.

## 13. Conclusion

Successfully deployed and monitored the PropertyLite
application using AWS ECS Fargate and CloudWatch.

Validated CPU alarm behavior through real application
traffic and investigated potential cost optimization
opportunities using Cost Explorer and AWS CLI.

## 14. Resource Cleanup and Verification

Successfully destroyed all 24 Terraform-managed resources.

Terraform result:
- 0 resources added.
- 0 resources changed.
- 24 resources destroyed.
- Terraform state verified as empty.

Manually deleted and verified:
- CloudWatch alarm: high-cpu-property-api.
- CloudWatch dashboard: training-dashboard.
- SNS topic: training-alerts.
- ECR repository: property-api, including stored images.

The ECS cluster, service, Week 11 VPC, security groups,
IAM execution role, and CloudWatch log group were removed.

The earlier training VPC and RDS manual snapshot were
intentionally retained for future review.

## 15. CPU Alarm Configuration

- Alarm name: high-cpu-property-api
- Metric: CPUUtilization
- Threshold: 70%
- Evaluation periods: 2
- Datapoints to alarm: 2
- Period: 60 seconds
- Notification: Amazon SNS email

Successfully verified alarm triggering, email notification,
and recovery after stopping the load test.

## 16. Additional Documentation

- [Cost Optimization Report](cost-optimization-report.md)
- [AWS Well-Architected Review](well-architected-review.md)


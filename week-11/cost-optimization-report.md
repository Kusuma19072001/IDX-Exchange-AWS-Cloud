# Week 11 — AWS Cost Optimization Report

## 1. Overview

- Date: December 3, 2026
- Application: PropertyLite
- Region: us-east-1
- Analysis period: November 26 – December 2, 2026
- Tools: AWS Cost Explorer, Trusted Advisor, AWS CLI

## 2. Objective

Analyze AWS resource costs, identify unnecessary spending,
investigate retained resources, and recommend cost
optimization strategies.

## 3. Cost Analysis

| AWS Service | Reported Cost |
|---|---:|
| Amazon RDS | $0.10 |
| Amazon ECS | $0.02 |
| Amazon VPC | $0.01 |
| Amazon S3 | $0.00 |
| AWS Secrets Manager | $0.00 |
| Amazon ECR | $0.00 |
| AWS Glue | $0.00 |
| Amazon CloudWatch | $0.00 |
| AWS KMS | $0.00 |
| Amazon SNS | $0.00 |
| Amazon SQS | $0.00 |
| Total | $0.13 |

Costs are based on the filtered Cost Explorer report.
Displayed amounts are rounded, and recent dates are
marked as estimated.

## 4. Key Findings

- Amazon RDS accounted for approximately 77% of
  the reported costs.
- Amazon ECS accounted for approximately 15%.
- Amazon VPC accounted for approximately 8%.
- RDS showed recurring daily costs despite having
  no active database instances in us-east-1.

## 5. RDS Cost Investigation

The AWS CLI was used to inspect database instances,
manual snapshots, and billing usage types.

### Investigation Results

| Parameter | Value |
|---|---|
| Active RDS instances in us-east-1 | None |
| Snapshot name | training-db-snapshot |
| Original database | training-db |
| Database engine | MySQL |
| Creation date | October 14, 2026 |
| Allocated storage | 20 GiB |
| Snapshot type | Manual |
| Snapshot status | Available |
| Billing usage type | RDS:ChargedBackupUsage |

The retained manual snapshot was identified as a
potential source of recurring backup storage costs.

The Cost Explorer API identified the backup usage
category, but the visible unblended cost values were
zero. The exact charges have not been fully reconciled
with the filtered console report.

## 6. Trusted Advisor

AWS Trusted Advisor was accessed to review cost
optimization recommendations.

Detailed cost optimization checks were restricted
under the current AWS Support plan.

Instead of upgrading to a paid support plan,
manual cost investigation was performed using
AWS Cost Explorer and AWS CLI.

## 7. Cost Optimization Recommendations

| Service | Recommendation |
|---|---|
| RDS | Remove unnecessary manual snapshots after confirming backup requirements. |
| ECS Fargate | Stop unused tasks and right-size CPU and memory. |
| VPC | Remove unused NAT gateways and public IPv4 addresses. |
| S3 | Configure lifecycle policies for unused objects. |
| ECR | Configure lifecycle policies for old container images. |
| CloudWatch | Configure appropriate log retention periods. |
| Secrets Manager | Remove unused secrets after dependency verification. |
| AWS Budgets | Continue monitoring spending and budget alerts. |

## 8. Action Plan

- Review the retained RDS snapshot before deletion.
- Verify Week 12 dependencies.
- Stop unnecessary compute resources after testing.
- Review unused networking resources.
- Continue monitoring AWS spending.
- Verify cost reductions after resource cleanup.

## 9. Lessons Learned

- Deleting an RDS instance does not automatically
  delete its manual snapshots.
- Retained backup storage can generate recurring costs.
- Cost Explorer provides visibility into service-level
  costs and usage categories.
- AWS CLI supports manual resource investigations.
- Trusted Advisor recommendations depend on the
  AWS Support plan.
- Resource cleanup is an important part of cloud
  cost management.

## 10. Conclusion

The cost optimization investigation identified retained
RDS backup storage as a potential optimization opportunity.

The reported AWS cost for the selected seven-day period
was $0.13, with Amazon RDS representing the largest share.

The RDS snapshot was retained pending verification of
future lab requirements. No realized cost savings are
claimed until cleanup and subsequent billing verification
are completed.

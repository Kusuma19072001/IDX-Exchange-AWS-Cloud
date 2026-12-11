# PropertyLite — Production Capstone Architecture

## Objective

Consolidate the AWS infrastructure and application
components developed during Weeks 1–11 into one
secure, automated, observable and reproducible
cloud deployment.

## Final Architecture

- Region: us-east-1
- Availability Zones: us-east-1a and us-east-1b
- VPC: 10.1.0.0/16
- Two public and two private subnets
- Internet Gateway and single NAT Gateway
- Internet-facing Application Load Balancer
- ECS Fargate tasks in private subnets
- Amazon ECR for container images
- DynamoDB for persistent property data
- IAM execution and application task roles
- GitHub Actions with OIDC authentication
- CloudWatch logs, dashboard and alarms
- SNS email notifications
- Terraform-managed infrastructure

## Consolidation of Previous Weeks

| Week | Previous Work | Final Implementation |
|------|---------------|----------------------|
| 01 | AWS account and budget | Reuse |
| 02 | IAM and S3 | Least-privilege IAM |
| 03 | EC2 deployment | Replace with ECS |
| 04 | Storage and databases | DynamoDB |
| 05 | VPC networking | Public/private VPC |
| 06 | ALB and Auto Scaling | ALB with ECS |
| 07 | Lambda and API Gateway | Retain as separate lab |
| 08 | Terraform | Consolidated infrastructure |
| 09 | Docker and ECS | Private Fargate tasks |
| 10 | CI/CD and OIDC | Main-only deployments |
| 11 | Observability | Final service monitoring |

## Application Changes

Replace CSV-based load_properties() with
DynamoDB-backed data retrieval while preserving
the existing PropertyLite API endpoints.

Use a production WSGI server for Flask.

## Advanced Production Features

1. Blue/green deployment with independent health
   checks, traffic switching and rollback.
2. Disaster-recovery drill with measured recovery
   time and observed data-loss window.

## Security

- No public IP addresses on ECS tasks.
- ECS ingress restricted to the ALB security group.
- DynamoDB access through least-privilege task IAM.
- GitHub OIDC restricted to the main branch.
- No hardcoded AWS credentials.
- Commit-specific container image tags.

## Cost and Lifecycle

Use small Fargate tasks and on-demand DynamoDB.
Review AWS costs before and after deployment.
Preserve the existing Properties table.
Provision a separate Terraform-managed data table
for reproducible capstone deployment.

Destroy capstone resources after verification.

A single NAT Gateway reduces lab costs but
introduces an availability dependency.

## Success Criteria

- Terraform can provision the complete environment.
- PropertyLite retrieves records from DynamoDB.
- GitHub Actions deploys changes from main.
- Blue/green cutover and rollback are demonstrated.
- Recovery behavior is tested and documented.
- CloudWatch monitoring is operational.
- Terraform destroy and rebuild are verified.

## Implementation Results

| Validation | Result |
|------------|--------|
| Terraform provisioning | Successful |
| DynamoDB integration | 3 sanitized records verified |
| Private ECS Fargate deployment | Successful |
| GitHub Actions OIDC authentication | Successful |
| Blue/green production cutover | Verified |
| Manual deployment rollback | Verified |
| ECS task recovery time | 68 seconds |
| Availability probes | 203 successful, 0 failed |
| Observed data loss | None during task failure test |
| CloudWatch monitoring | Verified |
| Infrastructure rebuild | Successful |
| Final Terraform destruction | 49 resources destroyed |
| Original Properties table | Preserved |

## Testing Limitations

- The resilience drill tested an ECS task failure,
  not a complete Availability Zone outage.
- The 68-second measurement represents infrastructure
  recovery time, not application downtime.
- Availability results represent sampled health probes.
- No database failure or concurrent-write recovery was tested.
- Automatic rollback execution and SNS email delivery
  were not independently confirmed.
- The single NAT Gateway remains an availability dependency.

## Final Status

**Implementation completed, tested, rebuilt and decommissioned.**

The capstone infrastructure has been destroyed to
avoid ongoing AWS charges. The original Properties
table remains preserved.

The GitHub Actions deployment workflow is disabled
to prevent deployment attempts against deleted resources.

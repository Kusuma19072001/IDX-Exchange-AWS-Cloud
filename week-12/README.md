# Week 12 — PropertyLite AWS Cloud Engineering Capstone

## Project Overview

The final capstone integrates the cloud engineering concepts
developed throughout Weeks 00–11 into a production-oriented
AWS deployment of PropertyLite, a Python Flask REST API
for accessing real estate property listings.

The project focuses on infrastructure automation, container
orchestration, database integration, secure CI/CD, deployment
strategies, observability, resilience, and cost management.

## Objectives

- Provision reproducible AWS infrastructure using Terraform.
- Deploy containerized applications using ECS Fargate.
- Expose application endpoints through an Application Load Balancer.
- Replace CSV-based storage with Amazon DynamoDB.
- Implement secure GitHub Actions CI/CD using AWS OIDC.
- Implement blue/green deployment and rollback.
- Evaluate application resilience through controlled task failure.
- Configure monitoring, alarms, and notifications.
- Validate infrastructure destruction and recreation.

## Architecture

The architecture uses a VPC spanning two Availability Zones,
with public and private subnets, an internet gateway,
and a single NAT Gateway.

The Application Load Balancer receives HTTP requests and
routes traffic to Blue or Green ECS Fargate services running
in private subnets.

The application retrieves property records from DynamoDB
using an IAM task role.

Architecture documentation:

- [Architecture Design](architecture/architecture.md)
- [Architecture Diagram](architecture/architecture-diagram.md)

## Technology Stack

| Category | Technologies |
|---|---|
| Cloud Platform | AWS |
| Infrastructure as Code | Terraform |
| Application | Python, Flask, Gunicorn |
| Containerization | Docker |
| Container Registry | Amazon ECR |
| Orchestration | Amazon ECS Fargate |
| Networking | VPC, ALB, NAT Gateway, Security Groups |
| Database | Amazon DynamoDB |
| Security | IAM, OIDC |
| CI/CD | GitHub Actions |
| Monitoring | Amazon CloudWatch |
| Notifications | Amazon SNS |
| Version Control | Git, GitHub |

## Infrastructure Implementation

Terraform manages the following infrastructure:

- VPC spanning two Availability Zones.
- Two public and two private subnets.
- Internet Gateway and single NAT Gateway.
- Application Load Balancer.
- Blue and Green target groups.
- Production and candidate testing listeners.
- ECS cluster and Fargate services.
- ECR repository with immutable image tags.
- DynamoDB table.
- IAM execution, application, and deployment roles.
- GitHub Actions OIDC identity provider.
- CloudWatch dashboard, logs, and alarms.
- SNS notification topic and email subscription.

## Application Implementation

PropertyLite was migrated from local CSV-based storage
to Amazon DynamoDB using the AWS SDK for Python (Boto3).

The application runs inside a Docker container using
Gunicorn and a non-root application user.

### API Endpoints

| Method | Endpoint | Purpose |
|---|---|---|
| GET | /health | Application health and version |
| GET | /properties | Retrieve property listings |
| GET | /properties?city=Sacramento | Filter listings by city |
| GET | /properties/DEMO-001 | Retrieve an individual listing |
| GET | /properties/INVALID-999 | Verify HTTP 404 handling |

Final application version: 1.3.

## Database Integration and Data Sanitization

The original Week 4 Properties table was preserved.

A separate Terraform-managed DynamoDB table named
propertylite-capstone-properties was created for the capstone.

The migration script reads source records, replaces original
listing identifiers with demo identifiers, and retains only
approved property fields.

Three sanitized records were migrated successfully.

The original source table was not modified.

Migration script:

[scripts/migrate_properties.py](scripts/migrate_properties.py)

## CI/CD Pipeline

GitHub Actions automates application deployment when
relevant application or deployment files change on main.

Pipeline stages:

1. Checkout source code.
2. Authenticate to AWS using OIDC federation.
3. Authenticate to Amazon ECR.
4. Build the Docker image.
5. Publish an immutable image tag.
6. Register a new ECS task definition.
7. Deploy the candidate environment.
8. Validate candidate application health and API responses.
9. Switch production traffic.
10. Verify the production deployment.

Long-lived AWS access keys are not required by the pipeline.

The deployment role trust policy restricts authentication
to the intended repository and main branch.

Workflow:

[GitHub Actions Deployment](../.github/workflows/deploy.yml)

## Blue/Green Deployment

Two ECS services and two ALB target groups provide
separate Blue and Green application environments.

The deployment script determines the active environment,
deploys the new application version to the inactive
environment, and validates candidate health before
switching production traffic.

### Verified Results

| Test | Result |
|---|---|
| Initial Blue deployment | Version 1.2 |
| Green candidate deployment | Version 1.3 |
| Production traffic switch | Successful |
| Manual rollback to Blue | Successful |
| Restore Green production traffic | Successful |

The deployment script also implements automatic rollback
logic for post-cutover validation failures.

A simulated failure test was attempted, but complete
automatic rollback execution logs were not independently
confirmed. Manual rollback was successfully verified.

Deployment script:

[scripts/deploy_blue_green.sh](scripts/deploy_blue_green.sh)

## Disaster Recovery and Resilience

A controlled ECS task failure was performed while
the application was serving production traffic.

One running ECS task was stopped, and ECS automatically
launched a replacement task.

### Measured Results

| Metric | Result |
|---|---|
| Infrastructure recovery time | 68 seconds |
| Total availability probes | 203 |
| Successful probes | 203 |
| Failed probes | 0 |
| Observed probe availability | 100% |
| Property records before failure | 3 |
| Property records after recovery | 3 |
| Data consistency | Matching SHA-256 checksums |
| Observed data loss | None |

This test demonstrates recovery from a single ECS task
failure, not a complete Availability Zone outage.

The 68-second measurement represents infrastructure
recovery time rather than measured application downtime.

Periodic probes cannot guarantee uninterrupted availability
between observations. No database failure or concurrent
write workload was simulated.

Detailed report:

[Disaster Recovery Report](documentation/disaster-recovery.md)

## Monitoring and Observability

CloudWatch was configured to monitor:

- ECS CPU utilization.
- ECS memory utilization.
- ALB request count.
- ALB target response time.
- Healthy target count.
- ALB HTTP 5XX errors.
- Application container logs.

Five CloudWatch alarms were configured:

- Blue ECS high CPU utilization.
- Green ECS high CPU utilization.
- Blue ECS high memory utilization.
- Green ECS high memory utilization.
- ALB HTTP 5XX errors.

SNS email subscription was configured and confirmed.
Final alarm email delivery evidence was not independently
verified.

## Security Implementation

- ECS tasks deployed in private subnets.
- Security groups restrict application access through the ALB.
- Separate ECS execution and application task roles.
- Scoped DynamoDB read permissions.
- GitHub Actions authentication using AWS OIDC.
- Repository and branch-restricted deployment trust policy.
- Immutable container image tags.
- Non-root application containers.
- Sanitized property records.
- Terraform state and sensitive variable files excluded from Git.

The training environment uses HTTP rather than HTTPS.
A production deployment should add TLS certificates,
restricted candidate endpoint access, and additional
security hardening.

## Infrastructure Reproducibility

The complete infrastructure lifecycle was successfully
demonstrated:

Provision -> Deploy -> Verify -> Destroy ->
Rebuild -> Restore Data -> Verify -> Destroy

### Rebuild Procedure

Run the following commands from the week-12 directory.

Initialize and validate Terraform:

    terraform -chdir=terraform init
    terraform -chdir=terraform validate

Configure required Terraform variables locally before
provisioning. Do not commit sensitive variable files.

Create the ECR repository first:

    terraform -chdir=terraform apply \
      -target=aws_ecr_repository.propertylite

Retrieve the repository URI:

    ECR_URI=$(terraform -chdir=terraform output -raw ecr_repository_url)
    ECR_REGISTRY="${ECR_URI%%/*}"

Authenticate Docker:

    aws ecr get-login-password --region us-east-1 |
    docker login --username AWS --password-stdin "$ECR_REGISTRY"

Build and publish the bootstrap image:

    docker build --platform linux/amd64 \
      -t "$ECR_URI:bootstrap-v1" app/

    docker push "$ECR_URI:bootstrap-v1"

Review and apply the complete Terraform configuration:

    terraform -chdir=terraform plan
    terraform -chdir=terraform apply

Restore sanitized DynamoDB records:

    python3 scripts/migrate_properties.py

Review the sanitized records before approving migration.

Activate the Blue ECS service if its desired count is zero:

    aws ecs update-service \
      --cluster propertylite-capstone-cluster \
      --service propertylite-capstone-blue \
      --desired-count 2 \
      --region us-east-1

Wait for ECS service stability:

    aws ecs wait services-stable \
      --cluster propertylite-capstone-cluster \
      --services propertylite-capstone-blue \
      --region us-east-1

Confirm that both Blue targets are healthy before testing.

Retrieve the application URL:

    APP_URL=$(terraform -chdir=terraform output -raw application_url)

Verify application endpoints:

    curl -fsS "$APP_URL/health"
    curl -fsS "$APP_URL/properties"
    curl -fsS "$APP_URL/properties/DEMO-001"

    curl -s -o /dev/null -w "%{http_code}\n" \
      "$APP_URL/properties/INVALID-999"

### Rebuild Verification

The rebuilt application successfully returned:

- Application health status: ok.
- Application version: 1.3.
- Two healthy ECS targets.
- Three restored property records.
- Successful individual property retrieval.
- HTTP 404 for an invalid property identifier.

The GitHub Actions workflow must remain disabled until
repository variables are updated for the rebuilt environment.

## Troubleshooting and Lessons Learned

| Issue | Resolution |
|---|---|
| GitHub Actions OIDC authentication failure | Corrected IAM trust policy to match the actual OIDC subject claim |
| ECR image dependency during rebuild | Created ECR and published the bootstrap image before provisioning ECS |
| HTTP 503 after infrastructure rebuild | Activated the Blue ECS service with two desired tasks |
| Empty database after rebuild | Restored sanitized records using the migration script |
| Infrastructure recovery after task failure | Verified ECS replacement and ALB target health |

## Cost Management

Cost optimization measures included:

- Single NAT Gateway for the training environment.
- On-demand DynamoDB capacity.
- ECR image lifecycle policy.
- Temporary ECS workloads.
- AWS Cost Explorer review.
- Destruction of temporary infrastructure after testing.

The single NAT Gateway reduces training costs but
introduces an Availability Zone dependency.

The final billing amount was not independently verified
after the rebuild. AWS billing data may be delayed.

## Final Infrastructure Cleanup

A reviewed Terraform destroy plan was executed after
the successful application rebuild.

Final destruction results:

    Resources: 0 added, 0 changed, 49 destroyed.

Terraform state was verified to contain no remaining
managed resources.

The following resources were checked in us-east-1:

- ECS clusters.
- ECR repositories.
- Application Load Balancers.
- Active or deleting NAT Gateways.
- Elastic IP addresses.
- Non-terminated EC2 instances.
- RDS instances.
- Capstone CloudWatch log groups.

No resources were returned by these checks.

The original Week 4 Properties DynamoDB table was preserved.

GitHub Actions deployment was disabled after testing.

These checks cover the listed services in us-east-1
and do not constitute a complete account-wide billing audit.

## Repository Structure

    week-12/
    ├── README.md
    ├── app/
    │   ├── app.py
    │   ├── Dockerfile
    │   ├── requirements.txt
    │   └── .dockerignore
    ├── architecture/
    │   ├── architecture.md
    │   └── architecture-diagram.md
    ├── terraform/
    │   ├── providers.tf
    │   ├── variables.tf
    │   ├── vpc.tf
    │   ├── security.tf
    │   ├── ecr.tf
    │   ├── ecs.tf
    │   ├── alb.tf
    │   ├── dynamodb.tf
    │   ├── iam.tf
    │   ├── oidc.tf
    │   ├── monitoring.tf
    │   └── outputs.tf
    ├── scripts/
    │   ├── deploy_blue_green.sh
    │   └── migrate_properties.py
    ├── documentation/
    └── screenshots/

## Evidence and Deliverables

### Project Documentation

| Deliverable | Link |
|-------------|------|
| Architecture design | [Architecture Documentation](architecture/architecture.md) |
| Architecture diagram | [AWS Architecture Diagram](architecture/architecture-diagram.md) |
| Infrastructure as Code | [Terraform Configuration](terraform/) |
| Application source code | [PropertyLite Application](app/) |
| Deployment automation | [Blue/Green Deployment Script](scripts/deploy_blue_green.sh) |
| Data migration | [DynamoDB Migration Script](scripts/migrate_properties.py) |
| CI/CD workflow | [GitHub Actions Workflow](../.github/workflows/deploy.yml) |
| Disaster recovery report | [Recovery Documentation](documentation/disaster-recovery.md) |
| Availability measurements | [Availability Summary](documentation/dr-availability-summary.txt) |
| Recovery time | [Recovery Measurement](documentation/dr-recovery-seconds.txt) |
| Provisioned resources | [Infrastructure Inventory](documentation/deployed-resources.txt) |

### Implementation Evidence

The following 25 screenshots document the major
implementation, deployment, testing and cleanup milestones.

| Category | Evidence |
|----------|----------|
| Architecture | [05 - Architecture Documentation](screenshots/05_Capstone_Architecture_Documentation.png) |
| Application | [06 - DynamoDB Integration](screenshots/06_PropertyLite_DynamoDB_Integration.png) |
| Terraform | [31 - Final Infrastructure Plan](screenshots/31_Final_Saved_Terraform_Plan.png) |
| Terraform | [32 - Infrastructure Apply](screenshots/32_Terraform_Apply_Success.png) |
| Networking | [34 - VPC and NAT Gateway](screenshots/34_VPC_and_NAT_Gateway_Verification.png) |
| Database | [40 - Data Migration Verification](screenshots/40_DynamoDB_Migration_and_Record_Verification.png) |
| Containers | [44 - ECR Container Image](screenshots/44_ECR_Container_Image_Verification.png) |
| Containers | [45 - ECS Running Tasks](screenshots/45_ECS_Blue_Service_Running_Tasks.png) |
| Load Balancing | [46 - Healthy ALB Targets](screenshots/46_ALB_Blue_Target_Group_Healthy.png) |
| API Testing | [48 - Live DynamoDB API Response](screenshots/48_Live_DynamoDB_Properties_API_Response.png) |
| API Testing | [50 - Invalid Property Error Handling](screenshots/50_API_Invalid_Property_Error_Handling.png) |
| CI/CD | [73 - GitHub Actions Success](screenshots/73_GitHub_Actions_CICD_Success.png) |
| Blue/Green | [74 - Production Traffic Cutover](screenshots/74_Blue_Green_Production_Traffic_Cutover.png) |
| Blue/Green | [75 - Manual Rollback Verification](screenshots/75_Blue_Green_Rollback_Verification.png) |
| Resilience | [78 - ECS Task Recovery Time](screenshots/78_ECS_Task_Failure_and_Recovery_Time.png) |
| Resilience | [79 - Recovery and Data Consistency](screenshots/79_Disaster_Recovery_and_Data_Consistency_Verification.png) |
| Resilience | [80 - Availability Metrics](screenshots/80_Disaster_Recovery_Availability_Metrics.png) |
| Observability | [81 - CloudWatch Dashboard](screenshots/81_Final_CloudWatch_Monitoring_Dashboard.png) |
| Cost Management | [83 - Cost Explorer Review](screenshots/83_Final_AWS_Cost_Explorer_Review.png) |
| Lifecycle | [84 - Terraform Destroy Plan](screenshots/84_Final_Terraform_Destroy_Plan.png) |
| Lifecycle | [85 - Initial Infrastructure Destruction](screenshots/85_Terraform_Capstone_Destroy_Success.png) |
| Reproducibility | [86 - Infrastructure Rebuild](screenshots/86_Terraform_Infrastructure_Rebuild_Success.png) |
| Reproducibility | [87 - Rebuilt Application Verification](screenshots/87_Rebuilt_Application_Verification.png) |
| Cleanup | [88 - Final Terraform Destruction](screenshots/88_Final_Terraform_Destroy_Success.png) |
| Cleanup | [89 - AWS Resource Cleanup Verification](screenshots/89_Final_AWS_Resource_Cleanup_Verification.png) |

[Browse all implementation screenshots](screenshots/)

The evidence represents historical deployment and
testing results. The capstone infrastructure has
been decommissioned and the deployment workflow
remains disabled.

## Future Production Improvements

- HTTPS using AWS Certificate Manager.
- NAT Gateways across multiple Availability Zones.
- Restricted candidate testing endpoint.
- DynamoDB backup and point-in-time recovery testing.
- Remote Terraform state management.
- Automated security scanning.
- Complete Availability Zone failure testing.
- More extensive application load testing.

## Conclusion

The PropertyLite capstone demonstrates the integration
of AWS infrastructure, container orchestration, database
services, secure CI/CD, deployment strategies, monitoring,
resilience testing, and Infrastructure as Code.

The application was successfully deployed, updated,
rolled back manually, recovered from a controlled ECS
task failure, rebuilt, verified, and decommissioned.

The project completes the technical implementation
of the AWS Cloud Engineer learning journey.

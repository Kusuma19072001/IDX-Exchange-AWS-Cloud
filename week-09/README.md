# Week 9 — Containers & Orchestration

## Overview

This week focused on containerizing the existing PropertyLite Flask application using Docker, publishing the container image to Amazon Elastic Container Registry (ECR), and deploying the application to Amazon ECS Fargate using Terraform.

The same PropertyLite application from earlier weeks was reused without introducing new application logic. Instead of managing EC2 instances, AWS Fargate was used to run the application in a managed container environment.

- Date: November 21, 2026
- Region: us-east-1
- Application: PropertyLite
- Deployment: AWS ECS Fargate
- Infrastructure as Code: Terraform
- Deployment method: AWS CLI and Terraform

## 1. Learning Objectives

- Understand Docker images, containers and image layers.
- Create a Dockerfile for an existing Flask application.
- Build and test a Docker image locally.
- Store container images in Amazon ECR.
- Understand ECS clusters, services and task definitions.
- Compare ECS Fargate and EC2 launch types.
- Provision container infrastructure using Terraform.
- Monitor container logs using Amazon CloudWatch.
- Diagnose common ECS task failures.
- Perform complete infrastructure cleanup.

## 2. Tools and Technologies

| Technology | Purpose |
|---|---|
| Docker Desktop | Container development and execution |
| WSL2 Ubuntu | Linux development environment |
| Python 3.12 | Container application runtime |
| Flask | PropertyLite REST API |
| Amazon ECR | Container image registry |
| Amazon ECS | Container orchestration |
| AWS Fargate | Managed container compute |
| Terraform | Infrastructure provisioning |
| AWS IAM | Task execution permissions |
| Amazon VPC | Network infrastructure |
| CloudWatch Logs | Application monitoring |
| AWS CLI | AWS resource management |
| curl | API endpoint verification |

## 3. Architecture

```mermaid
flowchart TD
    A[PropertyLite Source Code] --> B[Dockerfile]
    B --> C[Docker Image]
    C --> D[Amazon ECR]

    T[Terraform] --> E[ECS Cluster]
    T --> F[Task Definition]
    T --> G[ECS Service]
    T --> H[VPC and Security Group]

    E --> G
    F --> G
    G --> I[Fargate Task]
    D -->|Pull container image| I
    H --> I

    J[IAM Execution Role] -->|Image pull and logging permissions| I
    I --> K[CloudWatch Logs]

    L[Client - curl] --> M[Public IP - Port 8080]
    M --> H
    I --> N[PropertyLite Flask API]
    N -->|JSON Response| L
```

## 4. Lab 9.1 — Containerize and Deploy PropertyLite

### 4.1 Docker Environment Setup

Docker Desktop was installed on Windows using the WSL2 backend.

Docker installation was verified using:

```bash
docker --version
docker run hello-world
```

Docker version: 29.9.3

The hello-world container executed successfully, confirming that the Docker client could communicate with the Docker daemon.

### 4.2 Docker Permission Troubleshooting

During the initial Docker verification, the following error occurred:

```text
permission denied while trying to connect to the Docker API
at unix:///var/run/docker.sock
```

The Docker socket permissions and user group memberships were inspected using:

```bash
ls -l /var/run/docker.sock
groups
getent group docker
```

The user was listed in the Docker group configuration, but the active terminal session did not yet include that group membership.

An attempt to refresh the group using newgrp also revealed that the command was unavailable in the current Ubuntu environment.

After refreshing the terminal environment, Docker successfully executed the hello-world container.

**Lesson learned:** Linux group membership changes may require a new login session before the permissions become active.

### 4.3 Prepare Application Files

The existing PropertyLite application files were copied from Week 00 into the Week 09 directory.

- app.py
- requirements.txt
- rets_property_sample.csv

The original application logic was reused.

### 4.4 Create Dockerfile

```dockerfile
FROM python:3.12-slim

WORKDIR /app

COPY requirements.txt .

RUN pip install --no-cache-dir -r requirements.txt

COPY app.py rets_property_sample.csv .

EXPOSE 8080

CMD ["python3", "app.py"]
```

| Instruction | Purpose |
|---|---|
| FROM | Selects the Python base image |
| WORKDIR | Sets the container working directory |
| COPY | Copies dependencies and application files |
| RUN | Installs Python dependencies during image build |
| EXPOSE | Documents the application port |
| CMD | Defines the default container startup command |

Separating dependency installation from application file copying allows Docker to reuse cached dependency layers when the application changes.

### 4.5 Build Docker Image

```bash
docker build -t property-api .
docker images
```

The property-api:latest image was successfully created.

### 4.6 Local Container Testing

```bash
docker run -d \
  --name property-api-container \
  -p 127.0.0.1:8080:8080 \
  property-api:latest

docker ps
docker logs property-api-container
```

The application was verified locally using:

```bash
curl http://localhost:8080/health
curl http://localhost:8080/properties
```

Health response:

```json
{"status":"ok"}
```

The properties endpoint returned all three sample property records.

### 4.7 Create Amazon ECR Repository

AWS identity and region were verified using:

```bash
aws sts get-caller-identity
aws configure get region
```

Environment variables were configured dynamically:

```bash
export AWS_REGION=us-east-1

export ACCOUNT_ID=$(aws sts get-caller-identity \
  --query Account --output text)

export ECR_URI="${ACCOUNT_ID}.dkr.ecr.${AWS_REGION}.amazonaws.com"
```

The ECR repository was created using:

```bash
aws ecr create-repository \
  --repository-name property-api \
  --region us-east-1
```

### 4.8 Authenticate and Push Docker Image

```bash
aws ecr get-login-password --region us-east-1 | \
docker login --username AWS --password-stdin "$ECR_URI"

docker tag property-api:latest \
  "$ECR_URI/property-api:latest"

docker push "$ECR_URI/property-api:latest"
```

The uploaded image was verified using:

```bash
aws ecr describe-images \
  --repository-name property-api \
  --region us-east-1
```

Results:

- Repository: property-api
- Image tag: latest
- Registry image size: approximately 48.3 MB
- Image upload: successful

## 5. Terraform Infrastructure Provisioning

A separate Terraform configuration was created in the Week 09 directory using the VPC module from Week 08.

The Week 08 configuration remained unchanged.

### 5.1 Infrastructure Configuration

| Resource | Configuration |
|---|---|
| VPC | training-vpc-ecs |
| VPC CIDR | 10.1.0.0/16 |
| Public subnets | 2 |
| Private subnets | 2 |
| Availability Zones | us-east-1a, us-east-1b |
| NAT Gateway | Disabled |
| ECS Cluster | training-cluster |
| ECS Service | property-api-service |
| Task Definition Family | property-api |
| Launch Type | FARGATE |
| Desired Task Count | 1 |
| Network Mode | awsvpc |
| CPU | 256 units / 0.25 vCPU |
| Memory | 512 MiB |
| Container Port | 8080 |
| Public IP Assignment | Enabled |
| CloudWatch Log Group | /ecs/property-api |
| Log Retention | 7 days |

The NAT gateway was disabled to avoid unnecessary infrastructure costs.

The Fargate task was deployed in a public subnet with a public IP address, allowing it to access ECR and CloudWatch through the internet gateway.

The security group restricted inbound TCP port 8080 to the trusted client public IP.

### 5.2 IAM Execution Role

The following IAM role was provisioned:

ecs-task-execution-role

The AWS managed policy attached to this role was:

AmazonECSTaskExecutionRolePolicy

This policy provides permissions required for ECS to retrieve container images from ECR and publish container logs to CloudWatch.

The execution role is separate from an application task role, which would provide AWS permissions to application code running inside the container.

### 5.3 Terraform Initialization and Validation

```bash
export TF_VAR_allowed_cidr="$(curl -fsS https://checkip.amazonaws.com | tr -d '\r\n')/32"

terraform fmt
terraform init
terraform validate
```

Validation result:

```text
Success! The configuration is valid.
```

### 5.4 Terraform Plan

```bash
terraform plan
```

Plan result:

```text
Plan: 24 to add, 0 to change, 0 to destroy.
```

The execution plan was reviewed before deployment.

### 5.5 Terraform Apply

```bash
terraform apply
```

Terraform provisioned the infrastructure required to run PropertyLite on ECS Fargate.

## 6. ECS Deployment Verification

The ECS service was verified using:

```bash
aws ecs describe-services \
  --cluster training-cluster \
  --services property-api-service \
  --query 'services[0].{Service:serviceName,Status:status,Desired:desiredCount,Running:runningCount,Pending:pendingCount,LaunchType:launchType}' \
  --output table
```

Observed results:

| Parameter | Result |
|---|---|
| Service Status | ACTIVE |
| Launch Type | FARGATE |
| Desired Tasks | 1 |
| Running Tasks | 1 |
| Pending Tasks | 0 |

### 6.1 Retrieve Running Task

```bash
TASK_ARN=$(aws ecs list-tasks \
  --cluster training-cluster \
  --service-name property-api-service \
  --desired-status RUNNING \
  --query 'taskArns[0]' \
  --output text)
```

### 6.2 Retrieve Public IP

```bash
ENI_ID=$(aws ecs describe-tasks \
  --cluster training-cluster \
  --tasks "$TASK_ARN" \
  --query "tasks[0].attachments[0].details[?name=='networkInterfaceId'].value" \
  --output text)

PUBLIC_IP=$(aws ec2 describe-network-interfaces \
  --network-interface-ids "$ENI_ID" \
  --query 'NetworkInterfaces[0].Association.PublicIp' \
  --output text)
```

### 6.3 Live API Verification

```bash
curl --connect-timeout 10 "http://$PUBLIC_IP:8080/health"

curl --connect-timeout 10 "http://$PUBLIC_IP:8080/properties"
```

Health response:

```json
{"status":"ok"}
```

The properties endpoint successfully returned three property records.

This confirmed that the original PropertyLite application was successfully running in a container on AWS Fargate.

### 6.4 Export Task Definition

```bash
aws ecs describe-task-definition \
  --task-definition property-api \
  --query 'taskDefinition' \
  --output json > task-definition.json
```

The exported JSON contains the deployed task configuration, including CPU, memory, image reference, networking mode, execution role and logging configuration.

## 7. CloudWatch Monitoring

CloudWatch Logs were configured through the ECS task definition using the awslogs logging driver.

```bash
aws logs describe-log-streams \
  --log-group-name /ecs/property-api

aws logs tail /ecs/property-api --since 30m
```

Observed log events:

| Event | Time (UTC) | Result |
|---|---|---|
| Flask startup | 19:29:23 | Successful |
| Application listening on port 8080 | 19:29:23 | Successful |
| GET /health | 19:33:11 | HTTP 200 |
| GET /properties | 19:33:16 | HTTP 200 |

The Flask development server warning was expected for this training deployment. A production deployment should use a production-ready WSGI server.

## 8. Debug Lab 9.2 — ECS Task Will Not Stay Running

The ECS deployment operated successfully without an observed application startup failure.

The debugging procedure was reviewed through diagnostic checks rather than intentionally causing a deployment failure.

### 8.1 Check Stopped Tasks

```bash
aws ecs list-tasks \
  --cluster training-cluster \
  --service-name property-api-service \
  --desired-status STOPPED
```

If a stopped task is returned, inspect it using:

```bash
aws ecs describe-tasks \
  --cluster training-cluster \
  --tasks <stopped-task-arn> \
  --query 'tasks[0].{StoppedReason:stoppedReason,Containers:containers[*].{Reason:reason,ExitCode:exitCode}}'
```

### 8.2 Inspect ECS Service Events

```bash
aws ecs describe-services \
  --cluster training-cluster \
  --services property-api-service \
  --query 'services[0].events[:5].[createdAt,message]' \
  --output table
```

### 8.3 Verify Execution Role Permissions

```bash
aws iam list-attached-role-policies \
  --role-name ecs-task-execution-role \
  --output table
```

The AmazonECSTaskExecutionRolePolicy attachment was successfully verified.

### 8.4 Common Failure Scenarios

| Symptom | Possible Cause | Resolution |
|---|---|---|
| CannotPullContainerError | Incorrect image URI, permissions or networking | Verify ECR image, IAM role and connectivity |
| ResourceInitializationError | ECR or logging initialization failure | Inspect execution role and network access |
| Essential container exited | Application startup failure | Inspect container logs and exit code |
| Running task but API unreachable | Incorrect port or security group | Verify port mappings and inbound rules |
| Repeated task replacement | Container exits or health-check failures | Inspect stopped reasons and service events |

This deployment does not use an Application Load Balancer or target group. Therefore, target group health-check failures do not apply to the current architecture.

**Lesson learned:** ECS stopped reasons, service events and container logs provide the evidence required to diagnose task failures.

## 9. ECS Fargate vs EC2 Launch Type

| Feature | Fargate | EC2 Launch Type |
|---|---|---|
| Server management | Managed by AWS | Managed by the user |
| Infrastructure patching | AWS responsibility for underlying hosts | User responsibility for container instances |
| Compute allocation | Per task | EC2 instance capacity |
| Scaling | Task-level scaling | Task and instance capacity management |
| Operational overhead | Lower | Higher |
| Billing | Allocated task CPU and memory | Provisioned EC2 instances |

Fargate was selected for this lab because it eliminates the need to provision and maintain container host instances.

## 10. Resource Cleanup

Terraform-managed infrastructure was removed using:

```bash
terraform destroy
```

The ECR repository was created separately through AWS CLI and was therefore deleted separately:

```bash
aws ecr delete-repository \
  --repository-name property-api \
  --region us-east-1 \
  --force
```

Cleanup was verified using:

```bash
terraform state list

aws ecs list-clusters --region us-east-1

aws ecr describe-repositories --region us-east-1
```

Observed results:

- Terraform state list: empty
- ECS clusters: empty
- ECR repositories: empty

This prevented the Week 09 deployment from continuing to consume Fargate compute and ECR storage resources.

## 11. Security and Cost Considerations

- Restricted API access to a trusted public IPv4 address.
- Used an IAM execution role instead of embedding AWS credentials.
- Retrieved the AWS account ID dynamically.
- Disabled the NAT gateway.
- Configured seven-day CloudWatch log retention.
- Excluded Terraform state and downloaded provider files from Git.
- Removed deployed infrastructure after verification.
- Used HTTP and the Flask development server only for training purposes.

## 12. Repository Structure

```text
week-09/
├── .gitignore
├── .terraform.lock.hcl
├── Dockerfile
├── app.py
├── requirements.txt
├── rets_property_sample.csv
├── main.tf
├── task-definition.json
├── README.md
└── screenshots/
```

## 13. Screenshots and Evidence

### 01 Docker Installation and Verification

![01 Docker Installation and Verification](screenshots/01_Docker_Installation_and_Verification.png)

### 02 PropertyLite Dockerfile Configuration

![02 PropertyLite Dockerfile Configuration](screenshots/02_PropertyLite_Dockerfile_Configuration.png)

### 03 Docker Image Build Success

![03 Docker Image Build Success](screenshots/03_Docker_Image_Build_Success.png)

### 04 Local Container and Health Check

![04 Local Container and Health Check](screenshots/04_Local_Container_and_Health_Check.png)

### 05 ECR Repository Creation

![05 ECR Repository Creation](screenshots/05_ECR_Repository_Creation.png)

### 06 ECR Login and Image Tagging

![06 ECR Login and Image Tagging](screenshots/06_ECR_Login_and_Image_Tagging.png)

### 07 Docker Image Push to ECR

![07 Docker Image Push to ECR](screenshots/07_Docker_Image_Push_to_ECR.png)

### 08 ECR Image Verification

![08 ECR Image Verification](screenshots/08_ECR_Image_Verification.png)

### 09 Terraform ECS Configuration

![09 Terraform ECS Configuration](screenshots/09_Terraform_ECS_Configuration.png)

### 10 Terraform Init Success

![10 Terraform Init Success](screenshots/10_Terraform_Init_Success.png)

### 11 Terraform Validation Success

![11 Terraform Validation Success](screenshots/11_Terraform_Validation_Success.png)

### 12 Terraform ECS Plan

![12 Terraform ECS Plan](screenshots/12_Terraform_ECS_Plan.png)

### 13 Terraform Apply Execution

![13 Terraform Apply Execution](screenshots/13_Terraform_Apply_Execution.png)

### 14 Terraform Apply Success

![14 Terraform Apply Success](screenshots/14_Terraform_Apply_Success.png)

### 15 ECS Service Verification

![15 ECS Service Verification](screenshots/15_ECS_Service_Verification.png)

### 16 ECS Fargate Running Task

![16 ECS Fargate Running Task](screenshots/16_ECS_Fargate_Running_Task.png)

### 17 ECS Task Public IP

![17 ECS Task Public IP](screenshots/17_ECS_Task_Public_IP.png)

### 18 Live PropertyLite API Health Check

![18 Live PropertyLite API Health Check](screenshots/18_Live_PropertyLite_API_Health_Check.png)

### 19 ECS Task Definition JSON

![19 ECS Task Definition JSON](screenshots/19_ECS_Task_Definition_JSON.png)

### 20 CloudWatch Container Logs

![20 CloudWatch Container Logs](screenshots/20_CloudWatch_Container_Logs.png)

### 21 ECS Stopped Task Check

![21 ECS Stopped Task Check](screenshots/21_ECS_Stopped_Task_Check.png)

### 22 ECS Service Events

![22 ECS Service Events](screenshots/22_ECS_Service_Events.png)

### 23 ECS Execution Role Verification

![23 ECS Execution Role Verification](screenshots/23_ECS_Execution_Role_Verification.png)

### 24 Terraform Destroy Execution

![24 Terraform Destroy Execution](screenshots/24_Terraform_Destroy_Execution.png)

### 25 Terraform Destroy Success

![25 Terraform Destroy Success](screenshots/25_Terraform_Destroy_Success.png)

### 26 ECR Repository Deletion

![26 ECR Repository Deletion](screenshots/26_ECR_Repository_Deletion.png)

### 27 AWS Resource Cleanup Verification

![27 AWS Resource Cleanup Verification](screenshots/27_AWS_Resource_Cleanup_Verification.png)

## 14. Key Learnings

- Docker packages application code, runtime and dependencies into a portable image.
- Docker images are executable templates, while containers are running instances of those images.
- Amazon ECR provides a registry for storing container images.
- ECS task definitions describe how containers should run.
- ECS services maintain the desired number of tasks.
- Fargate removes the need to manage underlying EC2 container hosts.
- IAM execution roles enable image retrieval and log publishing.
- Terraform makes infrastructure provisioning reproducible.
- CloudWatch Logs and ECS service events support container troubleshooting.
- Infrastructure and image cleanup are essential for AWS cost management.

## 15. Final Outcome

Successfully containerized the existing PropertyLite application, uploaded the Docker image to Amazon ECR, provisioned ECS Fargate infrastructure using Terraform, verified the live API endpoints, monitored application logs through CloudWatch and completed AWS resource cleanup.

The application returned the expected health response:

```json
{"status":"ok"}
```

All 27 evidence screenshots and the exported ECS task definition are included with the Week 09 deliverables.

**Week 9 lab implementation and AWS resource cleanup: Completed.**

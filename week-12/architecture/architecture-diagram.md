# PropertyLite - Final Architecture

```mermaid
flowchart TD
    User[API Clients] --> ALB

    subgraph AWS[AWS - us-east-1]
        subgraph VPC[VPC - Two Availability Zones]
            subgraph Public[Public Subnets]
                ALB[Application Load Balancer]
                NAT[NAT Gateway]
            end

            subgraph Private[Private Subnets]
                Blue[ECS Fargate Blue]
                Green[ECS Fargate Green]
            end

            ALB --> BTG[Blue Target Group]
            ALB --> GTG[Green Target Group]
            BTG --> Blue
            GTG --> Green
            Blue --> NAT
            Green --> NAT
        end

        DB[(DynamoDB)]
        ECR[Amazon ECR]
        IAM[IAM Task Roles]
        CW[CloudWatch]
        SNS[Amazon SNS]

        Blue --> DB
        Green --> DB
        ECR --> Blue
        ECR --> Green
        IAM --> Blue
        IAM --> Green
        Blue --> CW
        Green --> CW
        ALB --> CW
        CW --> SNS
    end

    GitHub[GitHub Main Branch] --> Actions[GitHub Actions]
    Actions --> OIDC[AWS OIDC]
    OIDC --> ECR
    OIDC --> Deploy[ECS Deployment]
    Deploy --> Blue
    Deploy --> Green
    TF[Terraform] -. Infrastructure .-> AWS
```

## Implementation Status

**Completed, tested, rebuilt and decommissioned.**

This diagram represents the implemented Week 12
PropertyLite capstone architecture.

- ECS Fargate services deployed across two Availability Zones.
- DynamoDB-backed application successfully verified.
- GitHub Actions CI/CD and blue/green traffic switching tested.
- Manual deployment rollback verified.
- ECS task recovery completed in 68 seconds.
- All 203 availability probes returned HTTP 200.
- No data loss observed during the task failure test.
- Infrastructure destruction and rebuild verified.
- Final cleanup removed 49 Terraform-managed resources.

The infrastructure is no longer running.
The GitHub Actions deployment workflow is disabled.

**Design limitation:** A single NAT Gateway was used
to reduce training costs. The resilience test simulated
an ECS task failure, not a complete Availability Zone outage.

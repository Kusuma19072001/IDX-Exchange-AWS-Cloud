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

Status: Proposed architecture pending implementation.

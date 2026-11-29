# clmb AWS infrastructure

Terraform configuration for deploying the clmb Auth and Atelier backend services on AWS. Infrastructure is organized into reusable modules and managed from a single Terraform root.

## Architecture

- **Networking:** Amazon VPC spanning two Availability Zones, with cost-conscious networking and security groups controlling access.
- **Compute:** Amazon ECS on AWS Fargate, with independently deployable services behind a shared Application Load Balancer.
- **Container registry:** Amazon ECR stores versioned container images published by GitHub Actions.
- **Database:** Independent Neon PostgreSQL databases, provisioned outside Terraform.
- **Security:** AWS IAM, Secrets Manager and GitHub OIDC for temporary CI credentials.
- **Observability:** Amazon CloudWatch for application logs and infrastructure metrics.

Terraform provisions the load balancer and ECS services when `benchmark_enabled = true`.

```mermaid
flowchart TD
    Client[Client applications]

    subgraph AWS
        ALB[Application Load Balancer]
        subgraph ECS["Amazon ECS on Fargate"]
            Auth[Auth service]
            Atelier[Atelier service]
        end
        ECR[Amazon ECR]
        Secrets[AWS Secrets Manager]
        Logs[Amazon CloudWatch]
    end

    subgraph Neon
        AuthDB[(Auth PostgreSQL)]
        AtelierDB[(Atelier PostgreSQL)]
    end

    Client -->|HTTP| ALB
    ALB -->|"/api/auth/*"| Auth
    ALB -->|"/api/*"| Atelier
    Auth --> AuthDB
    Atelier --> AtelierDB
    ECR -.-> ECS
    Secrets -.-> ECS
    ECS -.-> Logs
```

## Structure

| Module | Responsibility |
| --- | --- |
| `networking` | VPC, subnets, routing and security groups |
| `registry` | ECR repositories |
| `secrets` | Secrets Manager resources |
| `iam` | Execution roles and CI permissions |
| `observability` | CloudWatch log groups |
| `load_balancing` | ALB, target groups and listener rules |
| `ecs` | ECS cluster, task definitions and services |

## Usage

Requires Terraform 1.10+ and authenticated AWS credentials with appropriate permissions. Run commands from this directory.

1. Copy `terraform.tfvars.example` to `terraform.tfvars` and provide the environment-specific values. Leave `benchmark_enabled = false` for the initial foundation deployment.
2. Initialize Terraform and review the configuration:

   ```sh
   terraform init
   terraform fmt -check -recursive
   terraform validate
   terraform plan -out=deployment.tfplan
   ```

3. Review the plan before applying it:

   ```sh
   terraform apply deployment.tfplan
   ```

If adopting existing AWS resources, use `imports.tf.example` to prepare import blocks and reconcile the configuration with the existing resources before applying. Do not apply an empty state against an existing deployment.

## Application deployment

- Populate the application secrets directly in Secrets Manager and initialize the Neon database schemas.
- Configure GitHub Actions using the `github_actions_variables` Terraform output and publish the container images to ECR.
- Set the image tags, database configuration and health check paths in `terraform.tfvars`.
- Set `benchmark_enabled = true` to provision the application services and load balancer, then plan and apply the changes.

GitHub Actions currently handles image publishing (CI). Application deployments are managed through Terraform by updating image tags; automated CD is not configured.

```mermaid
flowchart LR
    Source[Service repository] --> CI[GitHub Actions]
    CI --> Build[Docker build]
    Build --> ECR[Amazon ECR]
    ECR -.->|Select published image tags| Config["terraform.tfvars"]
    Config --> Terraform[Terraform plan and apply]
    Terraform --> ECS[Amazon ECS deployment]
```

## Infrastructure lifecycle

Set `benchmark_enabled = false` and apply a reviewed plan to remove the ECS services and ALB while preserving the foundational infrastructure. Retained resources may continue to incur charges.

The current load balancer configuration uses HTTP and is intended for non-production environments only. Configure HTTPS before exposing real user traffic.

Keep populated variable files, Terraform state, saved plans, credentials and environment-specific identifiers out of public source control. Use encrypted, access-controlled remote state with locking for shared deployments.

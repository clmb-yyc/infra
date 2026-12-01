# clmb AWS infrastructure

Terraform configuration for Auth and Atelier in Calgary (`ca-west-1`). The running environment was provisioned and tuned through the AWS console.

## Architecture

- **Networking:** `clmb-yyc-vpc` has two public subnets in separate Availability Zones and an internet gateway. There is no NAT gateway. Each task receives a public IP, and security groups restrict application ingress to the load balancer.
- **Compute:** `clmb-dev` runs one Fargate task per service. Auth uses 1 vCPU and 2 GiB on port 8081. Atelier uses 0.5 vCPU and 1 GiB on port 8080. The shared internet-facing `clmb-alb` routes `/api/auth/*` to Auth ahead of the broader `/api/*` rule for Atelier.
- **Container registry:** Amazon ECR stores versioned container images published by GitHub Actions.
- **Database:** Independent Neon PostgreSQL databases, provisioned outside Terraform.
- **Security:** Secrets Manager supplies each service's database credentials and the shared JWT signing secret. Atelier validates access tokens locally. GitHub Actions uses repository-scoped OIDC roles to publish images.
- **Observability:** ECS ships stdout to CloudWatch. Both apps can log structured metrics every five seconds. Metrics logging defaults to off, and the Actuator HTTP server is disabled in both apps.

Keep `benchmark_enabled = true` in the running environment's Terraform inputs. The name predates the long-running dev deployment.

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

## Validate locally

Requires Terraform 1.10+. Run commands from this directory.

```sh
terraform init -backend=false
terraform fmt -check
terraform validate
```

Use the [import template](imports.tf.example) to map existing AWS resources to Terraform addresses. Review an import-only plan before adopting the running environment.

## Application deployment

GitHub Actions publishes Linux AMD64 images with tags of the form `<commit SHA>-<run ID>-<run attempt>`. ECS deployments are currently manual. After a manual deployment, keep the local image and task inputs in sync before the next Terraform plan. The `github_actions_variables` output lists the three variables each workflow reads. Secret values and Neon database schemas are managed outside Terraform.

```mermaid
flowchart LR
    Source[Service repository] --> CI[GitHub Actions]
    CI --> Build[Docker build]
    Build --> ECR[Amazon ECR]
    ECR -.->|Select published image tags| ECS[Manual Amazon ECS deployment]
```

## Infrastructure lifecycle

Set `benchmark_enabled = false` and apply a reviewed plan to remove the ECS services and ALB while preserving the foundational infrastructure. Retained resources may continue to incur charges.

The current load balancer configuration uses HTTP and is intended for non-production environments only. Configure HTTPS before exposing real user traffic.

Keep populated variable files, Terraform state, saved plans, credentials and environment-specific identifiers out of public source control. Use encrypted, access-controlled remote state with locking for shared deployments.

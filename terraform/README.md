# clmb AWS infrastructure

Terraform configuration for the Auth and Atelier services in Calgary (`ca-west-1`). The foundation holds shared infrastructure between deployments. The runtime runs both APIs and can be torn down between benchmarks.

## Architecture

- **Networking.** `clmb-yyc-vpc` spans two public subnets in separate Availability Zones, with an internet gateway and no NAT gateway. ECS assigns each task a public IP. The ALB security group allows HTTP from the configured tester IPv4 address. The application security groups accept traffic from the ALB.
- **Compute.** `clmb-dev` runs one ECS Fargate task per service by default. Auth uses 1 vCPU and 2 GiB on port 8081. Atelier uses 0.5 vCPU and 1 GiB on port 8080.
- **Routing.** The shared, internet-facing `clmb-alb` routes `/api/auth/*` to Auth before the broader `/api/*` rule for Atelier. The default listener action returns 404. Both IP target groups check `/health` on the service port. The ECS startup grace periods are 120 seconds for Auth and 300 seconds for Atelier.
- **Container registry.** Amazon ECR stores versioned container images published by GitHub Actions.
- **Database and security.** Each service has its own Neon PostgreSQL database, managed outside Terraform. AWS Secrets Manager supplies the database credentials and shared JWT signing key. Atelier validates access tokens locally. GitHub Actions uses repository-scoped OIDC roles to publish images.
- **Observability.** ECS sends application logs to CloudWatch, with seven-day retention by default. Both apps support opt-in structured metrics logging every five seconds. The Actuator HTTP server is disabled in both apps.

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

The HTTP listener and tester-IP restriction are intended for development and benchmarks. Use HTTPS for real user traffic.

## Structure and state

Run Terraform from one of the two roots. Each has its own state and calls the reusable resource definitions under [`modules/`](modules/).

| Root | Modules and responsibilities |
| --- | --- |
| [Foundation](foundation/) | `networking` for the VPC, subnets, routes and security groups. `registry` for ECR. `secrets` for Secrets Manager resources. `iam` for GitHub OIDC, CI and ECS execution roles. `observability` for CloudWatch log groups. |
| [Runtime](runtime/) | `load_balancing` for the ALB, listener, listener rules and target groups. `ecs` for the cluster, task definitions and services. |

Use Terraform 1.10+ and AWS credentials for the intended account. The default backend is local. Keep a private backup of both state files. For shared deployments, use a private, encrypted, versioned S3 state bucket with distinct keys for foundation and runtime and locking enabled. Keep the bucket outside the runtime lifecycle. Keep populated inputs, imports, state, saved plans and credentials out of Git. Commit each root's `.terraform.lock.hcl`. [Terraform S3 backend](https://developer.hashicorp.com/terraform/language/backend/s3)

To initialize and validate a checkout without accessing a state backend, run these commands from `infra/terraform`:

```powershell
terraform -chdir=foundation init -backend=false
terraform -chdir=foundation validate
terraform -chdir=runtime init -backend=false
terraform -chdir=runtime validate
```

## Configure an environment

1. For a new environment, start with the [foundation inputs](foundation/terraform.tfvars.example) and [runtime inputs](runtime/terraform.tfvars.example). If those roots already have populated local input files, update those files. For a manually provisioned environment, follow [Adopt existing AWS resources](#adopt-existing-aws-resources) first.
2. Set the AWS account, subnet details, tester IPv4 CIDR, secret names and GitHub OIDC subjects in the foundation inputs. For a new foundation, run `terraform -chdir=foundation init`, preview a plan, and apply it after review.
3. Populate the secret values in Secrets Manager and initialize the Neon database schemas. Use the `github_actions_variables` foundation output to configure the repositories' Actions variables.
4. Set the image reference and credential-free JDBC URL for each service in the runtime inputs. `image_ref` accepts an immutable ECR tag or a `sha256` digest. ECS injects credentials from Secrets Manager at startup.

For benchmarks, set `metrics_logging_enabled`, `hikari_maximum_pool_size`, or `tomcat_max_threads` in the relevant runtime application entry. Use `auth_access_token_ttl` to override Auth's token lifetime. With these overrides omitted, the images use their application defaults, including disabled metrics logging and a 15-minute Auth token lifetime.

## Deploy or update the runtime

GitHub Actions builds Linux AMD64 images and publishes them to ECR with tags of the form `<commit SHA>-<run ID>-<run attempt>`. Select the published image in the runtime inputs, then deploy through Terraform.

```mermaid
flowchart LR
    Source[Service repository] --> CI[GitHub Actions]
    CI --> Build[Docker build]
    Build --> ECR[Amazon ECR]
    ECR -.->|Select a published tag or digest| Config["Runtime inputs"]
    Config --> Terraform[Terraform plan and apply]
    Terraform --> ECS[Amazon ECS deployment]
```

From `infra/terraform`, export the foundation identifiers when setting up the runtime or after foundation identifiers change. This file contains resource IDs and ARNs.

```powershell
terraform -chdir=foundation output -json runtime_inputs |
  Set-Content -Encoding ascii runtime/foundation.auto.tfvars.json
```

Run `terraform -chdir=runtime init` on a new checkout. Then preview the deployment, review the plan, and apply it.

```powershell
terraform -chdir=runtime plan '-out=deploy.tfplan'
terraform -chdir=runtime apply deploy.tfplan
terraform -chdir=runtime output -raw benchmark_base_url
```

Terraform waits for newly created ECS services to reach steady state. Use the URL from `benchmark_base_url` for client requests and benchmarks. Recreating the ALB gives it a new URL.

## Tear down the runtime

Preview the teardown and apply the saved plan when the environment can go offline.

```powershell
terraform -chdir=runtime plan -destroy '-out=teardown.tfplan'
terraform -chdir=runtime apply teardown.tfplan
```

The runtime teardown removes the ALB and ECS resources. The foundation retains networking, ECR images, Secrets Manager entries, IAM roles and CloudWatch log groups for the next deployment. The Neon databases stay in place. The VPC, ECR repositories, Secrets Manager entries and GitHub OIDC provider have Terraform deletion protection.

The historical active estimate was CAD $0.19–$0.22 per hour, including Fargate, load balancing, public IPv4 addresses and persistent services. Actual charges vary with usage. Scaling ECS to zero leaves the ALB running. A full runtime teardown stops the task and ALB charges, while retained secrets, images, logs and any Neon usage can still incur costs.

## Adopt existing AWS resources

Use this section once per manually provisioned environment. For subsequent sessions, use the deployment and teardown sections above.

1. Confirm the account and check for existing Terraform state. If a previous root already manages these resources, reconcile that state before importing. Each AWS object should be tracked at one Terraform address.
2. Use the [foundation import template](foundation/imports.tf.example) and [runtime import template](runtime/imports.tf.example) to prepare local `imports.tf` files with the live AWS IDs. Match the deployed settings, including the current ECS task revisions, JDBC URLs, IAM policies and any active benchmark overrides.
3. Initialize both roots and preview an import-only plan for each. Require zero resource additions, changes or deletions before applying. Record foundation imports first, then runtime imports. Confirm that a fresh plan for each root reports no changes.
4. Archive the populated import files outside the repository so future runtime deployments can create new resources. Keep the state files. [Terraform import workflow](https://developer.hashicorp.com/terraform/language/import/single-resource)

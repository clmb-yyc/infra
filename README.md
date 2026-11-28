# clmb infrastructure

Infrastructure and development environment configuration for the
clmb ecosystem.

The project uses Docker Compose for local development and AWS
for cloud deployments. Backend services are independently
containerized, deployed, and scaled.

## Local Development

Run the shared development services from sibling checkouts:

```text
clmb-yyc/
  infra/          # this repository
  atelier/
    api/
```

Install Docker with Compose, start Docker, and clone `atelier`
and `infra` with these directory names. Compose resolves the API
build context relative to `compose.yaml`, regardless of your
current working directory.

### Setup and Startup

1. Copy `.env.example` to `.env` in `infra` and set a local
   database password.

2. Generate a Base64-encoded JWT key from at least 32 random
   bytes, and set `ATELIER_JWT_SECRET` in `.env`.

   With OpenSSL:

   ```sh
   openssl rand -base64 32
   ```

   Alternatively, in PowerShell:

   ```powershell
   $bytes = New-Object byte[] 32
   [System.Security.Cryptography.RandomNumberGenerator]::Fill($bytes)
   [Convert]::ToBase64String($bytes)
   ```

3. From `infra`, run:

   ```sh
   docker compose up --build -d
   docker compose logs -f
   ```

The API waits for PostgreSQL to become healthy.

After API source changes, rebuild with:

```sh
docker compose up --build -d api
```

Stop the stack with:

```sh
docker compose down
```

### Connections

| Service | From the host | From Compose containers |
| --- | --- | --- |
| API | `http://127.0.0.1:8080` | `http://api:8080` |
| PostgreSQL | `127.0.0.1:5433`, database `atelier` | `postgres:5432`, database `atelier` |
| Kafka | `localhost:19092` | `kafka:9092` |

Use the database credentials from `.env`.

Kafka is available for development, but the API does not yet
publish or consume events.

Future service repositories can be checked out alongside
`infra` and added to Compose with sibling build paths such as
`../service`.

### Persistent Data

The project name `clmb` gives the named volumes
`clmb_postgres-data` and `clmb_kafka-data`.

`docker compose down` preserves them;
`docker compose down -v` deletes their data.

PostgreSQL initializes its user and password only on an empty
volume: editing `.env` does not change credentials in an
existing database. Update the database credentials separately
or remove the volume if its data is disposable.

Kafka persists its cluster identity in its volume. This
configuration uses cluster ID `MkU3OEVBNTcwNTJENDM2Qk`;
if an existing Kafka volume was initialized with another ID,
set `CLUSTER_ID` in `compose.yaml` to that existing ID or
remove the volume if its data is disposable.

## Cloud Infrastructure

The cloud infrastructure is designed around independently
deployable backend services, managed computing resources,
and cost-conscious infrastructure decisions.

### Technology Stack

| Component | Technology |
| --- | --- |
| Cloud Provider | AWS |
| Networking | Amazon VPC |
| Container Registry | Amazon ECR |
| Container Orchestration | Amazon ECS |
| Compute | AWS Fargate |
| Database | Neon PostgreSQL |
| Access Management | AWS IAM |
| Secret Management | AWS Secrets Manager |
| CI/CD | GitHub Actions |
| Load Balancing | AWS Application Load Balancer |
| Observability | Amazon CloudWatch |

### Architecture

The following diagram represents the intended cloud architecture.

```mermaid
flowchart TD
    Client[Client Applications]

    subgraph AWS
        ALB[Application Load Balancer]

        subgraph ECS[ECS Cluster]
            Atelier[Atelier Service]
            Auth[Auth Service]
        end

        ECR[Elastic Container Registry]
        Secrets[Secrets Manager]
        Logs[CloudWatch]
    end

    subgraph Neon
        AtelierDB[(Atelier PostgreSQL)]
        AuthDB[(Auth PostgreSQL)]
    end

    Client --> ALB
    ALB --> Atelier
    ALB --> Auth

    Atelier --> AtelierDB
    Auth --> AuthDB

    ECR -.-> ECS
    Secrets -.-> ECS
    ECS -.-> Logs
```

Atelier and Auth are independent backend services that share
cloud infrastructure while maintaining separate application
lifecycles and database ownership.

### Networking and Compute

Application workloads execute on AWS Fargate within an Amazon
VPC spanning multiple Availability Zones.

ECS manages the deployment, scheduling, replacement, and
scaling of application containers. Each backend has its own
task definition and ECS service, allowing compute requirements
and deployment schedules to be configured independently.

An Application Load Balancer is intended to provide a stable
entry point for client applications, handling HTTPS, request
routing, health checks, and traffic distribution.

Network access is restricted through security groups following
the principle of least privilege.

### Database Infrastructure

PostgreSQL databases are hosted on Neon rather than
self-managed database instances.

Each backend service maintains ownership of its respective
database, preventing unnecessary coupling between services.

Database schemas must be initialized before deploying
applications that perform schema validation during startup.

### Security and Configuration

Application configuration and infrastructure permissions are
managed independently of container images and source code.

AWS Secrets Manager stores sensitive application configuration,
while IAM roles provide narrowly scoped permissions to
application workloads and deployment pipelines.

Secrets are injected into containers at runtime through ECS.

Credentials, signing keys, and environment-specific
infrastructure configurations are not maintained in this
repository's public documentation.

## Continuous Integration and Deployment

Each backend repository maintains its own GitHub Actions
workflow for building and publishing container images.

```mermaid
flowchart LR
    Source[Source Code]
    CI[GitHub Actions]
    Build[Docker Build]
    Registry[Amazon ECR]
    Deploy[ECS Deployment]

    Source --> CI
    CI --> Build
    Build --> Registry
    Registry -.-> Deploy
```

Container images are built using each service's Dockerfile
and published to Amazon ECR with immutable, traceable
version tags.

GitHub Actions authenticates with AWS using OpenID Connect
(OIDC), eliminating the need to maintain permanent AWS
access keys in GitHub.

Container publishing and application deployment are treated
as separate responsibilities.

The intended deployment model allows each backend service
to be updated, scaled, and rolled back independently.

## Infrastructure Design Decisions

### Fargate over Self-Managed EC2

Fargate eliminates the need to provision, patch, and maintain
underlying container instances. This allows infrastructure
management to focus on application workloads rather than
individual servers.

### Neon over Amazon RDS

Neon's serverless PostgreSQL offering provides a cost-effective
database solution for workloads with variable demand, without
requiring dedicated database instances to run continuously.

### Cost-Conscious Networking

Networking components are selected according to application
requirements rather than provisioned by default. Additional
managed networking resources are introduced only when their
operational or security benefits justify their costs.

### Independent Service Deployments

Backend services maintain separate container repositories,
runtime configurations, database ownership, and deployment
pipelines. This reduces coupling and allows individual
services to evolve independently.

### Availability and Scalability

Infrastructure spans multiple Availability Zones to support
future workload replication and horizontal scaling.

Application availability depends on workload redundancy,
database availability, and the availability of external
dependencies, rather than network topology alone.

### Deferred Event-Driven Infrastructure

Kafka is available in the local development environment but
will not be introduced into the cloud infrastructure until
application services require asynchronous event processing.

## Infrastructure as Code

The long-term objective is to maintain cloud infrastructure
definitions within this repository, allowing infrastructure
to be versioned, reproduced, reviewed, and maintained
alongside the application ecosystem.

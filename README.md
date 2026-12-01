# clmb infrastructure

This repository contains the shared Docker Compose setup for local development and Terraform for AWS deployments.

## Local development

Check out `infra`, `auth`, and `atelier` as sibling directories. From `infra`:

1. Copy [`.env.example`](.env.example) to `.env`, set the database credentials, and set `AUTH_JWT_SECRET` to a Base64-encoded key generated from at least 32 random bytes. Compose supplies the same key to both APIs.
2. Start the databases with `docker compose up -d auth-db atelier-db`. For fresh volumes, initialize the `auth` and `atelier` schemas before starting the APIs. Both APIs validate their schemas at startup.
3. Run `docker compose up --build -d` to start the full stack. Run `docker compose down` to stop it.

| Service | Local address |
| --- | --- |
| Auth API | `http://127.0.0.1:8081` |
| Atelier API | `http://127.0.0.1:8080` |
| Auth PostgreSQL | `127.0.0.1:5434` |
| Atelier PostgreSQL | `127.0.0.1:5433` |
| Kafka | `localhost:19092` |

## AWS infrastructure

Terraform lives in [`terraform/`](terraform/). See the [Terraform README](terraform/README.md) for the AWS architecture and configuration. GitHub Actions publishes images to ECR, and ECS deployments are currently manual.

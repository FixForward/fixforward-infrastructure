# FixForward local development

This repository owns the shared local infrastructure and orchestration for FixForward.

## Current scope (important)

The checked-in `docker-compose.yml` currently starts **dependencies only**: PostgreSQL 16 (`localhost:5432`), RabbitMQ 4 management (`localhost:5672`, UI `http://localhost:15672`), and Silo, an S3-compatible MinIO alternative (`localhost:9000`, console `http://localhost:9001`).

It does **not yet start** the Spring Boot microservices, ML worker, or React frontend. Full application orchestration is being added incrementally; a healthy infrastructure stack is not a healthy complete FixForward deployment.

## Prerequisites

- Windows 11, Docker Desktop using the Linux container engine and WSL 2
- Git
- Java 21 and Maven (some current service Dockerfiles expect a locally packaged JAR)
- Node.js LTS/npm and Python 3.12 for local development outside containers

## First-time setup (PowerShell)

```powershell
Copy-Item .env.example .env
# Edit .env and replace every change_me value with a local-only password.
.\scripts\local.ps1 config
.\scripts\local.ps1 up
.\scripts\local.ps1 status
```

The helper creates `.env` from the template if missing. Keep it private; never commit real API keys, signing secrets, passwords, or OAuth client secrets.

## Infrastructure endpoints

| Component | Local endpoint | Credentials |
|---|---|---|
| PostgreSQL | `localhost:5432` | Values in `.env` |
| RabbitMQ AMQP | `localhost:5672` | Values in `.env` |
| RabbitMQ management | `http://localhost:15672` | Values in `.env` |
| S3-compatible API | `http://localhost:9000` | Values in `.env` |
| Object storage console | `http://localhost:9001` | Values in `.env` |

Compose creates the initial database named by `POSTGRES_DB`. Each microservice must use its own database/schema boundary as defined by its configuration and migrations. Do not point multiple services at a shared application schema.

## Commands

```powershell
.\scripts\local.ps1 config   # validate rendered Compose configuration
.\scripts\local.ps1 up       # start dependency containers
.\scripts\local.ps1 status   # show container state
.\scripts\local.ps1 logs     # follow dependency logs
.\scripts\local.ps1 down     # stop containers; retain named volumes
.\scripts\local.ps1 reset    # destructive: stop and remove Compose volumes
```

## Application configuration still required

Each service needs verified local configuration, its own database, migrations, and service URL. OAuth2 issuer/JWT settings must agree between Identity, Gateway, and resource servers. AI requires a locally supplied provider API key when using a hosted model. Notification acceptance requires a local SMTP test sink or configured transport. Document storage needs a bucket and matching S3 endpoint/credentials.

## Full-stack readiness checklist

- [ ] Audit service ports, environment variable names, health endpoints, and dependencies against each service's actual configuration.
- [ ] Make every application Dockerfile build from a clean checkout (some existing Dockerfiles currently expect `target/*.jar` to exist first).
- [ ] Add staged Compose profiles for dependencies, core services, and the complete app.
- [ ] Provision separate service databases and an object-storage bucket.
- [ ] Add Windows startup/status/log/shutdown helpers for the application stack.
- [ ] Add repeatable test data for customer, provider, technician, and administrator roles.
- [ ] Verify MATCHED and NO_ELIGIBLE_PROVIDERS, quotation-to-booking-to-notification, and the complete customer/provider journey.

A successful dependency startup is only the first milestone; it is not evidence that end-to-end acceptance has passed.

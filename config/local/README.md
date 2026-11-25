# FixForward Local Development Configuration

## Prerequisites

- Java 21
- Maven
- Node.js and npm
- Python
- Git
- Docker Desktop
- PostgreSQL
- RabbitMQ

## Local Services

| Service | Host | Port |
|---|---|---|
| API Gateway | localhost | 8080 |
| PostgreSQL | localhost | 5432 |
| RabbitMQ | localhost | 5672 |
| RabbitMQ Management | localhost | 15672 |
| MinIO API | localhost | 9000 |
| MinIO Console | localhost | 9001 |
| Frontend | localhost | 5173 |

## Environment Variables

Use the root `.env.example` as the reference for shared infrastructure variables.

Each service must maintain its own environment configuration.

Never commit actual credentials or secrets.

## Development Guidelines

1. Start the required infrastructure services before dependent applications.
2. Use separate databases for individual microservices.
3. Keep service credentials outside source control.
4. Use the local Spring profile during development.
5. Verify service health before testing integrations.
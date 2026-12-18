# FixForward development deployment

## Prerequisites

- Docker Compose v2.
- A populated `.env` containing protected JWT/OAuth values.
- At least 16 GB RAM for the complete stack and full acceptance testing.

## Deploy

```powershell
.\scripts\deploy-dev.ps1 -EnvFile .env -Build
```

The script validates both Compose files, starts the full profile, waits for health checks, and prints the final service state. It does not remove containers, volumes, images, or databases.

## Backup and rollback

```powershell
.\scripts\backup-dev.ps1 -OutputDirectory .\backups
.\scripts\rollback-dev.ps1 -BackupFile .\backups\fixforward-postgres-YYYYMMDD-HHMMSS.sql
```

Backups must be stored outside source control. Test a restore on an isolated database before using it for recovery.

## Image publishing

The `Publish FixForward Images` workflow publishes immutable SHA tags and `latest` tags to GHCR on `main` pushes. It scans each image for unfixed CRITICAL/HIGH vulnerabilities before publishing. Package publishing requires the repository's `GITHUB_TOKEN` to have package-write permission; no personal token is embedded in the workflow.

## Production deployment boundary

This repository provides development Compose deployment and image publishing. A production deployment still requires an explicitly selected target, protected environment secrets, DNS/TLS configuration, and an approved rollback policy. Those values must be supplied through GitHub environment configuration and are intentionally not committed.

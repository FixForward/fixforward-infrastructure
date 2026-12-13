param(
    [Parameter(Position = 0)]
    [ValidateSet("up", "down", "status", "logs", "config", "reset")]
    [string]$Action = "up"
)

$ErrorActionPreference = "Stop"
$Root = Split-Path -Parent $PSScriptRoot
Push-Location $Root
try {
    if (-not (Get-Command docker -ErrorAction SilentlyContinue)) {
        throw "Docker CLI was not found. Install and start Docker Desktop first."
    }
    docker info *> $null
    if ($LASTEXITCODE -ne 0) {
        throw "Docker Engine is not running. Start Docker Desktop with the Linux container engine."
    }

    if (-not (Test-Path ".env")) {
        if (-not (Test-Path ".env.example")) { throw ".env.example is missing." }
        Copy-Item ".env.example" ".env"
        Write-Warning "Created .env from .env.example. Edit local passwords before exposing services."
    }

    $Compose = @("compose", "--env-file", ".env")
    switch ($Action) {
        "up"     { & docker @Compose "up" "-d" }
        "down"   { & docker @Compose "down" }
        "status" { & docker @Compose "ps" }
        "logs"   { & docker @Compose "logs" "-f" "--tail=100" }
        "config" { & docker @Compose "config" }
        "reset"  {
            Write-Warning "This removes persisted PostgreSQL, RabbitMQ, and object-storage data."
            $answer = Read-Host "Type DELETE to continue"
            if ($answer -ne "DELETE") { Write-Host "Cancelled."; break }
            & docker @Compose "down" "-v"
        }
    }
    if ($LASTEXITCODE -ne 0) { throw "docker compose command failed with exit code $LASTEXITCODE." }
}
finally {
    Pop-Location
}

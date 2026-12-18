[CmdletBinding()]
param(
    [Parameter(Mandatory)] [string]$BackupFile,
    [string]$PostgresContainer = 'fixforward-postgres'
)

$ErrorActionPreference = 'Stop'
if (-not (Test-Path -LiteralPath $BackupFile -PathType Leaf)) {
    throw "Backup file not found: $BackupFile"
}

Get-Content -LiteralPath $BackupFile -Raw | docker exec -i $PostgresContainer psql -U postgres
if ($LASTEXITCODE -ne 0) { throw 'PostgreSQL restore failed.' }


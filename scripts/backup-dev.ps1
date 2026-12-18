[CmdletBinding()]
param(
    [string]$OutputDirectory = '.\\backups',
    [string]$PostgresContainer = 'fixforward-postgres'
)

$ErrorActionPreference = 'Stop'
New-Item -ItemType Directory -Force -Path $OutputDirectory | Out-Null
$stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
$file = Join-Path $OutputDirectory "fixforward-postgres-$stamp.sql"

docker exec $PostgresContainer pg_dumpall -U postgres | Out-File -Encoding utf8 $file
if ($LASTEXITCODE -ne 0) { throw 'PostgreSQL backup failed.' }
Write-Output (Resolve-Path $file)


[CmdletBinding()]
param(
    [string]$EnvFile = '.env',
    [switch]$Build
)

$ErrorActionPreference = 'Stop'
$compose = @('--env-file', $EnvFile, '-f', 'docker-compose.yml', '-f', 'docker-compose.full.yml', '--profile', 'full')

docker compose @compose config --quiet
if ($LASTEXITCODE -ne 0) { throw 'Compose validation failed.' }

$up = @('compose') + $compose + @('up', '--detach', '--wait', '--wait-timeout', '900')
if ($Build) { $up += '--build' }
docker @up
if ($LASTEXITCODE -ne 0) { throw 'Development deployment failed.' }

docker compose @compose ps


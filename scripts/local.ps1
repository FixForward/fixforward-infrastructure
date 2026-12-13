param(
    [Parameter(Position = 0)]
    [ValidateSet("up", "down", "status", "logs", "config", "reset")]
    [string]$Action = "up",

    [ValidateSet("infra", "core", "full")]
    [string]$Profile = "infra"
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
        Write-Warning "Created .env from .env.example. Change local passwords before exposing services."
    }

    $script:EnvironmentText = Get-Content -Raw ".env"
    function Set-GeneratedEnvironmentValue([string]$Name, [string]$Value) {
        $Pattern = "(?m)^$([regex]::Escape($Name))=.*$"
        if ($script:EnvironmentText -match $Pattern) {
            $Current = [regex]::Match($script:EnvironmentText, $Pattern).Value.Substring($Name.Length + 1).Trim()
            if (-not [string]::IsNullOrWhiteSpace($Current) -and -not $Current.StartsWith("REPLACE_WITH_") -and $Current -ne "change_me") {
                return
            }
            $script:EnvironmentText = [regex]::Replace(
                $script:EnvironmentText,
                $Pattern,
                [System.Text.RegularExpressions.MatchEvaluator]{ param($Match) "$Name=$Value" }
            )
        } else {
            $script:EnvironmentText += "`n$Name=$Value"
        }
    }

    $Rsa = [System.Security.Cryptography.RSA]::Create(2048)
    try {
        Set-GeneratedEnvironmentValue "OAUTH2_RSA_PRIVATE_KEY_BASE64" ([Convert]::ToBase64String($Rsa.ExportPkcs8PrivateKey()))
        Set-GeneratedEnvironmentValue "OAUTH2_RSA_PUBLIC_KEY_BASE64" ([Convert]::ToBase64String($Rsa.ExportSubjectPublicKeyInfo()))
    } finally {
        $Rsa.Dispose()
    }
    foreach ($Name in @(
        "FIXFORWARD_JWT_SECRET",
        "MATCHING_OAUTH2_CLIENT_SECRET",
        "DOCUMENT_OAUTH2_CLIENT_SECRET",
        "QUOTATION_OAUTH2_CLIENT_SECRET",
        "BOOKING_OAUTH2_CLIENT_SECRET",
        "NOTIFICATION_OAUTH2_CLIENT_SECRET"
    )) {
        $RandomBytes = [System.Security.Cryptography.RandomNumberGenerator]::GetBytes(32)
        $Secret = [Convert]::ToBase64String($RandomBytes)
        if ($Name -ne "FIXFORWARD_JWT_SECRET") {
            $Secret = $Secret.TrimEnd("=").Replace("+", "-").Replace("/", "_")
        }
        Set-GeneratedEnvironmentValue $Name $Secret
    }
    [System.IO.File]::WriteAllText(".env", $script:EnvironmentText, [System.Text.UTF8Encoding]::new($false))

    if ($Profile -ne "infra") {
        $SourceRootSetting = [regex]::Match($script:EnvironmentText, "(?m)^FIXFORWARD_SOURCE_ROOT=(.*)$").Groups[1].Value.Trim()
        if ([string]::IsNullOrWhiteSpace($SourceRootSetting)) {
            throw "FIXFORWARD_SOURCE_ROOT is missing in .env."
        }
        $SourceRoot = [System.IO.Path]::GetFullPath((Join-Path $Root $SourceRootSetting))
        $RequiredCheckouts = @(
            "fixforward-identity-service", "fixforward-api-gateway", "fixforward-product-service",
            "fixforward-provider-service", "fixforward-repair-request-service", "fixforward-matching-service"
        )
        if ($Profile -eq "full") {
            $RequiredCheckouts += @(
                "fixforward-ai-service", "fixforward-document-service", "fixforward-quotation-service",
                "fixforward-booking-job-service", "fixforward-notification-service",
                "fixforward-lifecycle-service", "fixforward-frontend"
            )
        }
        foreach ($Repository in $RequiredCheckouts) {
            if (-not (Test-Path (Join-Path $SourceRoot $Repository))) {
                throw "Missing service checkout '$Repository' under '$SourceRoot'. Clone the FixForward service repositories there before starting profile '$Profile'."
            }
        }
    }

    $Compose = @("compose", "--env-file", ".env", "--parallel", "1", "-f", "docker-compose.yml")
    if ($Profile -ne "infra") {
        $Compose += @("-f", "docker-compose.full.yml", "--profile", $Profile)
    }

    switch ($Action) {
        "up" {
            if ($Profile -eq "infra") {
                & docker @Compose "up" "-d" "--wait" "--wait-timeout" "180"
            } else {
                & docker @Compose "up" "-d" "--build" "--wait" "--wait-timeout" "900"
            }
        }
        "down"   { & docker @Compose "down" }
        "status" { & docker @Compose "ps" "--all" }
        "logs"   { & docker @Compose "logs" "-f" "--tail=100" }
        "config" { & docker @Compose "config" "--quiet" }
        "reset"  {
            Write-Warning "This removes persisted PostgreSQL, RabbitMQ, and object-storage data."
            $Answer = Read-Host "Type DELETE to continue"
            if ($Answer -ne "DELETE") { Write-Host "Cancelled."; break }
            & docker @Compose "down" "-v"
        }
    }
    if ($LASTEXITCODE -ne 0) { throw "docker compose command failed with exit code $LASTEXITCODE." }
}
finally {
    Pop-Location
}


# Weekly GitLab backup. Stops the container briefly, 7z's config+data+logs, restarts.
# Register as a Scheduled Task to run weekly. Keeps 4 most recent archives.

$ErrorActionPreference = "Stop"

# Set $Root to the absolute path of this repo on your machine.
$Root      = Split-Path -Parent (Split-Path -Parent $MyInvocation.MyCommand.Path)
$BackupDir = Join-Path $Root "backups"
$Stamp     = Get-Date -Format "yyyy-MM-dd_HHmm"
$Archive   = Join-Path $BackupDir "gitlab-$Stamp.7z"

# 7z from Git for Windows usr/bin, fallback to Program Files
$SevenZip = @(
    "C:\Program Files\7-Zip\7z.exe",
    "C:\Program Files\Git\usr\bin\7z.exe"
) | Where-Object { Test-Path $_ } | Select-Object -First 1

if (-not $SevenZip) { throw "7z.exe not found. Install 7-Zip or Git for Windows." }
New-Item -ItemType Directory -Force -Path $BackupDir | Out-Null

Write-Host "Stopping GitLab container..."
Push-Location $Root
docker compose stop gitlab | Out-Null
try {
    Write-Host "Creating $Archive ..."
    & $SevenZip a -t7z -mx=5 -ms=on $Archive `
        (Join-Path $Root "config") `
        (Join-Path $Root "data")   `
        (Join-Path $Root "logs")   | Out-Null
    if ($LASTEXITCODE -ne 0) { throw "7z failed with code $LASTEXITCODE" }
    Write-Host "Backup OK: $Archive"
} finally {
    Write-Host "Restarting GitLab container..."
    docker compose start gitlab | Out-Null
    Pop-Location
}

# Retention: keep 4 newest
Get-ChildItem $BackupDir -Filter "gitlab-*.7z" |
    Sort-Object LastWriteTime -Descending |
    Select-Object -Skip 4 |
    ForEach-Object {
        Write-Host "Pruning old backup: $($_.Name)"
        Remove-Item $_.FullName -Force
    }

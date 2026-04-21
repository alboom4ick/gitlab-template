# Register the weekly backup as a Scheduled Task. Run as Administrator ONCE.

$ErrorActionPreference = "Stop"

$ScriptPath = Join-Path (Split-Path -Parent $MyInvocation.MyCommand.Path) "backup.ps1"
$TaskName   = "GitLab Vault Weekly Backup"

if (-not (Test-Path $ScriptPath)) { throw "Missing: $ScriptPath" }

$Action    = New-ScheduledTaskAction -Execute "powershell.exe" `
             -Argument "-NoProfile -ExecutionPolicy Bypass -File `"$ScriptPath`""
$Trigger   = New-ScheduledTaskTrigger -Weekly -DaysOfWeek Sunday -At 3:15am
$Settings  = New-ScheduledTaskSettingsSet -StartWhenAvailable `
             -RunOnlyIfNetworkAvailable -AllowStartIfOnBatteries `
             -DontStopIfGoingOnBatteries
$Principal = New-ScheduledTaskPrincipal -UserId $env:USERNAME `
             -LogonType S4U -RunLevel Highest

Unregister-ScheduledTask -TaskName $TaskName -Confirm:$false -ErrorAction SilentlyContinue
Register-ScheduledTask -TaskName $TaskName `
    -Action $Action -Trigger $Trigger -Settings $Settings -Principal $Principal `
    -Description "Weekly 7z of GitLab config+data+logs. Keeps 4 newest."

Write-Host "Registered. View with: Get-ScheduledTask -TaskName '$TaskName'"

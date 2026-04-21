# Allow GitLab ports ONLY on the Tailscale interface. Run as Administrator.
# Idempotent: removes any previous rules with the same names before re-adding.

$ErrorActionPreference = "Stop"

$rules = @(
    @{ Name = "GitLab HTTP (Tailscale only)"; Port = 8929 },
    @{ Name = "GitLab SSH (Tailscale only)";  Port = 2222 }
)

foreach ($r in $rules) {
    Get-NetFirewallRule -DisplayName $r.Name -ErrorAction SilentlyContinue | Remove-NetFirewallRule
    New-NetFirewallRule `
        -DisplayName $r.Name `
        -Direction Inbound `
        -Action Allow `
        -Protocol TCP `
        -LocalPort $r.Port `
        -InterfaceAlias "Tailscale" `
        -Profile Any `
        -Enabled True | Out-Null
    Write-Host "Added rule: $($r.Name) on TCP $($r.Port) (Tailscale interface only)"
}

Write-Host "`nVerification:"
Get-NetFirewallRule -DisplayName "GitLab *" |
    Format-Table DisplayName, Enabled, Direction, Action

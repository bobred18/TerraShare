param([string]$World)
$ErrorActionPreference = "Stop"
Set-Location $PSScriptRoot
. "$PSScriptRoot\lib.ps1"

git fetch --quiet

# Warn if I left a lock active from a previous session.
$me = $env:USERNAME
foreach ($s in Get-Shares) {
    if ((Get-LockHolder $s) -eq $me) {
        Write-Host "NOTE: you still hold the lock on '$s'." -ForegroundColor Yellow
        Write-Host "If you finished earlier without uploading, run Upload.bat for it now.`n"
    }
}

$World = Select-Share -Name $World
if (-not $World) { Read-Host "`nPress Enter to close"; exit 1 }

if (-not (Invoke-TakeWorld $World)) { Read-Host "`nPress Enter to close"; exit 1 }

Write-Host "Launching tModLoader..."
Start-Process "steam://rungameid/$SteamAppId"

Write-Host "REMEMBER: run Upload.bat when you're done playing!" -ForegroundColor Yellow

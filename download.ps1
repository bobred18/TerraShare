param([string]$World)
$ErrorActionPreference = "Stop"
Set-Location $PSScriptRoot
. "$PSScriptRoot\lib.ps1"

$World = Select-Share -Name $World
if (-not $World) { Read-Host "`nPress Enter to close"; exit 1 }

if (-not (Invoke-TakeWorld $World)) { Read-Host "`nPress Enter to close"; exit 1 }

Write-Host "REMEMBER: run Upload.bat when you're done playing!" -ForegroundColor Yellow
Read-Host "`nPress Enter to close"

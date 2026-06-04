param([string]$World)
$ErrorActionPreference = "Stop"
Set-Location $PSScriptRoot
. "$PSScriptRoot\lib.ps1"

# Default to the world this machine last took, if not given explicitly.
if (-not $World -and (Test-Path $CurrentFile)) {
    $World = (Get-Content $CurrentFile -Raw | Out-String).Trim()
}

$World = Select-Share -Name $World
if (-not $World) { Read-Host "`nPress Enter to close"; exit 1 }

Invoke-ReleaseWorld $World

Read-Host "`nPress Enter to close"

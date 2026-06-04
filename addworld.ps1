param(
    [string]$Source,   # path or URL to a .wld file (you can drag-drop it onto AddWorld.bat)
    [string]$Name      # optional share name; defaults to the world's file name
)
$ErrorActionPreference = "Stop"
Set-Location $PSScriptRoot
. "$PSScriptRoot\lib.ps1"

if (-not $Source) {
    $Source = Read-Host "Path or URL to the .wld file"
}
$Source = $Source.Trim().Trim('"')
if (-not $Source) { Write-Host "Nothing given." -ForegroundColor Red; Read-Host "`nPress Enter to close"; exit 1 }

$cleanup = $null
if ($Source -match '^https?://') {
    Write-Host "Downloading world from URL..." -ForegroundColor Cyan
    $leaf = [System.IO.Path]::GetFileName(($Source -split '\?')[0])
    if (-not $leaf -or $leaf -notmatch '\.wld$') { $leaf = "downloaded.wld" }
    $tmp = Join-Path $env:TEMP $leaf
    Invoke-WebRequest -Uri $Source -OutFile $tmp
    $Source  = $tmp
    $cleanup = $tmp
}

if (-not (Test-Path $Source)) {
    Write-Host "File not found: $Source" -ForegroundColor Red
    Read-Host "`nPress Enter to close"; exit 1
}

$wldName = Split-Path $Source -Leaf
if ($wldName -notmatch '\.wld$') {
    Write-Host "That doesn't look like a .wld world file: $wldName" -ForegroundColor Red
    Read-Host "`nPress Enter to close"; exit 1
}

if (-not $Name) { $Name = [System.IO.Path]::GetFileNameWithoutExtension($wldName) }
# Make the name safe for a folder.
$Name = ($Name -replace '[\\/:*?"<>|]', '_').Trim()

$shareDir = Join-Path $WorldsRepo $Name
if (Test-Path $shareDir) {
    Write-Host "A world called '$Name' already exists. Pick another name (AddWorld.bat <path> <name>)." -ForegroundColor Red
    Read-Host "`nPress Enter to close"; exit 1
}

Set-Location $RepoRoot
git pull --quiet

New-Item -ItemType Directory -Force -Path $shareDir | Out-Null
Copy-Item $Source (Join-Path $shareDir $wldName) -Force
if (Test-Path "$Source.bak") { Copy-Item "$Source.bak" $shareDir -Force }

# Start with a free lock.
"" | Set-Content (Join-Path $shareDir "LOCK")

# Capture the current mod setup (enabled.json + the .tmod files it enables)
# so everyone who downloads this world gets exactly the same mods.
Sync-ModsOut $Name
Write-Host "Captured your current mods for '$Name'." -ForegroundColor Green

git add -A
git commit -m "add world: $Name" --quiet
git push --quiet

if ($cleanup) { Remove-Item $cleanup -ErrorAction SilentlyContinue }

Write-Host "World '$Name' added and shared. Friends can now pick it in Play.bat." -ForegroundColor Green
Read-Host "`nPress Enter to close"

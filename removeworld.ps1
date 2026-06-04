param(
    [string]$World,
    [switch]$Force   # skip the "locked by someone else" check
)
$ErrorActionPreference = "Stop"
Set-Location $PSScriptRoot
. "$PSScriptRoot\lib.ps1"

git pull --quiet

$World = Select-Share -Name $World
if (-not $World) { Read-Host "`nPress Enter to close"; exit 1 }

# Don't yank a world out from under someone who's playing it.
$me = $env:USERNAME
$holder = Get-LockHolder $World
if ($holder -and $holder -ne $me -and -not $Force) {
    Write-Host "BLOCKED: '$World' is currently locked by '$holder' (they may be playing)." -ForegroundColor Red
    Write-Host "Re-run with -Force only if you're sure they're done."
    Read-Host "`nPress Enter to close"; exit 1
}

# Removing a shared world is destructive (it stays in git history, but vanishes
# for everyone on the next pull) - require typing the name to confirm.
Write-Host "This will remove world '$World' from the shared repo for everyone." -ForegroundColor Yellow
$confirm = Read-Host "Type the world name to confirm"
if ($confirm -ne $World) {
    Write-Host "Names don't match - aborted." -ForegroundColor Red
    Read-Host "`nPress Enter to close"; exit 1
}

Remove-Item (Join-Path $WorldsRepo $World) -Recurse -Force

# Prune mod files no longer used by ANY remaining world.
$stillUsed = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::OrdinalIgnoreCase)
foreach ($s in Get-Shares) {
    foreach ($m in Get-EnabledMods (Join-Path $WorldsRepo "$s\enabled.json")) {
        [void]$stillUsed.Add($m)
    }
}
$pruned = 0
if (Test-Path $ModsRepo) {
    foreach ($tmod in Get-ChildItem $ModsRepo -Filter *.tmod -File -ErrorAction SilentlyContinue) {
        if (-not $stillUsed.Contains($tmod.BaseName)) {
            Remove-Item $tmod.FullName -Force
            $pruned++
        }
    }
}
if ($pruned -gt 0) { Write-Host "Pruned $pruned mod file(s) no longer used by any world." -ForegroundColor DarkGray }

# If this machine had that world selected for upload, forget it.
if (Test-Path $CurrentFile) {
    $cur = (Get-Content $CurrentFile -Raw | Out-String).Trim()
    if ($cur -eq $World) { Remove-Item $CurrentFile -ErrorAction SilentlyContinue }
}

git add -A
git commit -m "remove world: $World" --quiet
git push --quiet

Write-Host "World '$World' removed from the shared repo." -ForegroundColor Green
Write-Host "Note: the local .wld copy in your tModLoader folder is left untouched." -ForegroundColor DarkGray
Read-Host "`nPress Enter to close"

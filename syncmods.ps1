$ErrorActionPreference = "Stop"
Set-Location $PSScriptRoot
. "$PSScriptRoot\lib.ps1"

git pull --quiet

# Push the currently-enabled mods (their .tmod files) into the shared repo.
# Use this when you add or update mods without playing a specific world.
$saved = Save-ModFiles
Write-Host "Saved $saved mod file(s) to the shared repo." -ForegroundColor Green

git add -A
git diff --cached --quiet
if ($LASTEXITCODE -ne 0) {
    git commit -m "sync mods ($saved files)" --quiet
    git push --quiet
    Write-Host "Mods uploaded. Friends get them next time they download a world." -ForegroundColor Green
} else {
    Write-Host "Nothing changed - the shared mods are already up to date." -ForegroundColor DarkGray
}

Read-Host "`nPress Enter to close"

$ErrorActionPreference = "Stop"
Set-Location $PSScriptRoot
. "$PSScriptRoot\lib.ps1"

Write-Host ""
Write-Host "  TerraShare - share tModLoader worlds with friends over Git" -ForegroundColor Cyan
Write-Host "  ----------------------------------------------------------"
Write-Host ""
Write-Host "  COMMANDS" -ForegroundColor Yellow
Write-Host "    Play.bat        Pick a world, pull it, sync mods, take the lock, launch the game."
Write-Host "    Download.bat    Grab a world (and take the lock) without launching the game."
Write-Host "    Upload.bat      After playing: upload your changes and release the lock."
Write-Host "    AddWorld.bat    Share a new world. Drag a .wld onto it, or paste a path/URL."
Write-Host "    RemoveWorld.bat Remove a shared world from the repo (asks to confirm)."
Write-Host "    SyncMods.bat    Push your currently-enabled mods to the repo (no world needed)."
Write-Host "    Help.bat        Show this help."
Write-Host ""
Write-Host "  TYPICAL FLOW" -ForegroundColor Yellow
Write-Host "    1) Someone runs AddWorld once to share a world (captures the mod set too)."
Write-Host "    2) Everyone clones the repo, then uses Play -> [game] -> Upload."
Write-Host "    3) Only one person per world at a time - the lock enforces it."
Write-Host ""
Write-Host "  GOOD TO KNOW" -ForegroundColor Yellow
Write-Host "    - ALWAYS run Upload when you finish, or the lock stays under your name."
Write-Host "    - Mods are synced as files (.tmod), so no Steam Workshop hunting is needed."
Write-Host "    - Each world remembers its own enabled-mod list; different worlds can differ."
Write-Host "    - Different worlds can be played by different people at the same time."
Write-Host "    - Terminal use: scripts accept a world name, e.g.  .\play.ps1 Eldoria"
Write-Host ""
Write-Host "  CONFIG (edit the top of lib.ps1 if your install is non-standard)" -ForegroundColor Yellow
Write-Host "    Worlds: $WorldsDir"
Write-Host "    Mods:   $ModsDir"
Write-Host ""

$shares = @(Get-Shares)
Write-Host "  SHARED WORLDS" -ForegroundColor Yellow
if ($shares.Count -eq 0) {
    Write-Host "    (none yet - add one with AddWorld.bat)"
} else {
    $me = $env:USERNAME
    foreach ($s in $shares) {
        $h = Get-LockHolder $s
        if (-not $h)        { $status = "[free]" }
        elseif ($h -eq $me) { $status = "[LOCKED by you]" }
        else                { $status = "[LOCKED by $h]" }
        Write-Host ("    - {0,-20} {1}" -f $s, $status)
    }
}
Write-Host ""

Read-Host "Press Enter to close"

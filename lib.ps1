# lib.ps1 - shared helpers for TerraShare (dot-sourced by the other scripts)

# --- Configuration --------------------------------------------------------
# Override these if your tModLoader install lives somewhere non-standard.
$TmlData    = "$env:USERPROFILE\Documents\My Games\Terraria\tModLoader"
$WorldsDir  = "$TmlData\Worlds"   # where tModLoader keeps .wld files
$ModsDir    = "$TmlData\Mods"     # where tModLoader keeps enabled.json
$SteamAppId = "1281930"           # tModLoader on Steam

# --- Paths inside this repo ----------------------------------------------
$RepoRoot    = $PSScriptRoot
$WorldsRepo  = Join-Path $RepoRoot "worlds"
$ModsRepo    = Join-Path $RepoRoot "mods"             # shared .tmod files (union of all worlds)
$CurrentFile = Join-Path $RepoRoot ".current-world"   # local only (gitignored)

# --- Helpers --------------------------------------------------------------

function Get-Shares {
    if (-not (Test-Path $WorldsRepo)) { return @() }
    @(Get-ChildItem $WorldsRepo -Directory | ForEach-Object { $_.Name })
}

function Get-LockHolder([string]$Share) {
    $lock = Join-Path $WorldsRepo "$Share\LOCK"
    if (Test-Path $lock) { (Get-Content $lock -Raw -ErrorAction SilentlyContinue | Out-String).Trim() }
    else { "" }
}

function Get-WorldFileName([string]$Share) {
    # The .wld inside a share keeps its real tModLoader filename.
    $f = Get-ChildItem (Join-Path $WorldsRepo $Share) -Filter *.wld -File -ErrorAction SilentlyContinue |
         Select-Object -First 1
    if ($f) { $f.Name } else { $null }
}

function Select-Share {
    param([string]$Name)

    $shares = @(Get-Shares)
    if ($shares.Count -eq 0) {
        Write-Host "No worlds have been shared yet. Add one with AddWorld.bat." -ForegroundColor Yellow
        return $null
    }
    if ($Name) {
        if ($shares -contains $Name) { return $Name }
        Write-Host "World '$Name' was not found." -ForegroundColor Red
        return $null
    }
    if ($shares.Count -eq 1) { return $shares[0] }

    Write-Host "Available worlds:" -ForegroundColor Cyan
    for ($i = 0; $i -lt $shares.Count; $i++) {
        $holder = Get-LockHolder $shares[$i]
        $status = if ($holder) { "[LOCKED by $holder]" } else { "[free]" }
        Write-Host ("  {0}) {1,-20} {2}" -f ($i + 1), $shares[$i], $status)
    }
    $sel = Read-Host "Pick a world (number)"
    $idx = 0
    if ([int]::TryParse($sel, [ref]$idx) -and $idx -ge 1 -and $idx -le $shares.Count) {
        return $shares[$idx - 1]
    }
    Write-Host "Invalid choice." -ForegroundColor Red
    return $null
}

# Read the list of enabled mod internal names from an enabled.json file.
function Get-EnabledMods([string]$JsonPath) {
    if (-not (Test-Path $JsonPath)) { return @() }
    try {
        # Assign first: in Windows PowerShell 5.1 ConvertFrom-Json emits the
        # array as a single pipeline object, so @(... | ConvertFrom-Json) would
        # nest it. @($data) on the captured array enumerates correctly in both.
        $data = Get-Content $JsonPath -Raw | ConvertFrom-Json
        return @($data)
    } catch { return @() }
}

# Install shared mods FROM the repo into the game, then apply this world's list.
function Sync-ModsIn([string]$Share) {
    New-Item -ItemType Directory -Force -Path $ModsDir | Out-Null

    # Install every shared .tmod file (the union across all worlds).
    if (Test-Path $ModsRepo) {
        $tmods = @(Get-ChildItem $ModsRepo -Filter *.tmod -File -ErrorAction SilentlyContinue)
        if ($tmods.Count -gt 0) {
            Copy-Item (Join-Path $ModsRepo "*.tmod") $ModsDir -Force
            Write-Host "Installed $($tmods.Count) mod file(s)." -ForegroundColor Green
        }
    }

    # Apply this world's enabled-mod list.
    $src = Join-Path $WorldsRepo "$Share\enabled.json"
    if (Test-Path $src) {
        $target = Join-Path $ModsDir "enabled.json"
        if (Test-Path $target) { Copy-Item $target "$target.bak" -Force }
        Copy-Item $src $target -Force
        Write-Host "Enabled-mod list synced for '$Share'." -ForegroundColor Green
    }
}

# Find all Steam library roots (handles libraries on other drives).
function Get-SteamLibraryRoots {
    $steam = $null
    foreach ($key in 'HKCU:\Software\Valve\Steam','HKLM:\SOFTWARE\WOW6432Node\Valve\Steam','HKLM:\SOFTWARE\Valve\Steam') {
        try {
            $p = Get-ItemProperty -Path $key -ErrorAction Stop
            if     ($p.SteamPath)   { $steam = $p.SteamPath;   break }
            elseif ($p.InstallPath) { $steam = $p.InstallPath;  break }
        } catch {}
    }
    if (-not $steam) { return @() }
    $steam = $steam -replace '/','\'

    $roots = [System.Collections.Generic.List[string]]::new()
    $roots.Add($steam)
    $vdf = "$steam\steamapps\libraryfolders.vdf"
    if (Test-Path $vdf) {
        $text = Get-Content $vdf -Raw
        foreach ($m in [regex]::Matches($text, '"path"\s+"([^"]+)"')) {
            $roots.Add(($m.Groups[1].Value -replace '\\\\','\'))
        }
    }
    $roots | Select-Object -Unique
}

# Map of ModName -> newest .tmod file, scanned from the Steam Workshop folders.
function Get-WorkshopMods {
    $map = @{}
    foreach ($root in Get-SteamLibraryRoots) {
        $content = "$root\steamapps\workshop\content\$SteamAppId"
        try { if (-not (Test-Path -LiteralPath $content)) { continue } } catch { continue }
        Get-ChildItem -LiteralPath $content -Recurse -Filter *.tmod -File -ErrorAction SilentlyContinue | ForEach-Object {
            $name = $_.BaseName
            if (-not $map.ContainsKey($name) -or $_.LastWriteTime -gt $map[$name].LastWriteTime) {
                $map[$name] = $_
            }
        }
    }
    $map
}

# Copy the .tmod for each currently-enabled mod into the repo mods/ folder.
# Looks in the tModLoader Mods folder first, then the Steam Workshop folders.
# Returns the number of mod files saved.
function Save-ModFiles {
    New-Item -ItemType Directory -Force -Path $ModsRepo | Out-Null
    $live = Join-Path $ModsDir "enabled.json"
    $count = 0
    $workshop = $null   # built lazily, only if a mod is missing from the Mods folder
    foreach ($name in Get-EnabledMods $live) {
        $tmod = Join-Path $ModsDir "$name.tmod"
        if (Test-Path $tmod) {
            Copy-Item $tmod $ModsRepo -Force
            $count++
            continue
        }
        if ($null -eq $workshop) { $workshop = Get-WorkshopMods }
        if ($workshop.ContainsKey($name)) {
            Copy-Item $workshop[$name].FullName (Join-Path $ModsRepo "$name.tmod") -Force
            Write-Host "  pulled '$name' from the Steam Workshop." -ForegroundColor DarkGray
            $count++
        } else {
            Write-Host "  note: '$name' is enabled but no $name.tmod found (Mods folder or Workshop)." -ForegroundColor DarkYellow
        }
    }
    $count
}

# Capture the current mod setup FROM the game back INTO the repo:
# this world's enabled.json, plus the .tmod files it enables.
function Sync-ModsOut([string]$Share) {
    $live = Join-Path $ModsDir "enabled.json"
    if (Test-Path $live) {
        Copy-Item $live (Join-Path $WorldsRepo "$Share\enabled.json") -Force
    }
    [void](Save-ModFiles)
}

# Pull latest, take the lock for a world, copy it into tModLoader, sync mods.
# Returns $true on success.
function Invoke-TakeWorld([string]$Share) {
    $me = $env:USERNAME
    Set-Location $RepoRoot
    git pull --quiet

    $holder = Get-LockHolder $Share
    if ($holder -and $holder -ne $me) {
        Write-Host "BLOCKED: '$Share' is currently in use by '$holder'." -ForegroundColor Red
        Write-Host "Wait until they run Upload.bat to release it."
        return $false
    }

    # Take the lock and publish it immediately so others can see it.
    $me | Set-Content (Join-Path $WorldsRepo "$Share\LOCK")
    git add -- "worlds/$Share/LOCK"
    git commit -m "lock: $Share by $me" --quiet
    git push --quiet

    # Copy the world into tModLoader.
    New-Item -ItemType Directory -Force -Path $WorldsDir | Out-Null
    Copy-Item (Join-Path $WorldsRepo "$Share\*.wld")     $WorldsDir -Force -ErrorAction SilentlyContinue
    Copy-Item (Join-Path $WorldsRepo "$Share\*.wld.bak") $WorldsDir -Force -ErrorAction SilentlyContinue

    Sync-ModsIn $Share

    # Remember which world this is, so Upload.bat knows what to push back.
    $Share | Set-Content $CurrentFile

    Write-Host "World '$Share' is ready. The lock is yours." -ForegroundColor Green
    return $true
}

# Copy the world back from tModLoader, sync mods, release the lock, push.
function Invoke-ReleaseWorld([string]$Share) {
    Set-Location $RepoRoot
    $shareDir = Join-Path $WorldsRepo $Share

    $wld = Get-WorldFileName $Share
    if ($wld) {
        $live = Join-Path $WorldsDir $wld
        if (Test-Path $live)        { Copy-Item $live        $shareDir -Force }
        if (Test-Path "$live.bak")  { Copy-Item "$live.bak"  $shareDir -Force }
    } else {
        Write-Host "WARNING: no .wld found in the share; skipping world copy." -ForegroundColor Yellow
    }

    Sync-ModsOut $Share

    # Release the lock.
    "" | Set-Content (Join-Path $shareDir "LOCK")

    git add -A
    $stamp = Get-Date -Format "yyyy-MM-dd HH:mm"
    git commit -m "world update: $Share ($stamp)" --quiet
    git push --quiet

    Remove-Item $CurrentFile -ErrorAction SilentlyContinue
    Write-Host "World '$Share' uploaded, lock released." -ForegroundColor Green
}

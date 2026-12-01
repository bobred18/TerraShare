# TerraShare — share tModLoader worlds with friends over Git

Keep one (or several) tModLoader worlds in sync across friends, using a shared
Git repo. Each world has its own **lock** so only one person edits it at a time —
but two people *can* play two different worlds at once. The mod list is synced
too, so everyone runs the same mods.

## First-time setup

TerraShare is a **template** — each friend group runs its own private Git repo
so only your group can push worlds and take locks.

### 1. Create your group's private repo (one person, once)

- Click **Use this template** on GitHub (or create a new **private** repo and
  push a copy of these files into it).
- Invite your friends as collaborators with **write** access (Settings →
  Collaborators).

### 2. Set up each computer (everyone, once)

1. Install **Git for Windows**: https://git-scm.com/download/win
   (the default options during install are fine — just click "Next").
2. Clone **your group's private repo** anywhere on your disk:
   ```
   git clone https://github.com/<your-user>/<your-terrashare-repo>.git TerraShare
   ```
3. Done. From now on you just double-click the `.bat` files.

> **Requirements:** Windows, Git for Windows, and tModLoader (Steam by default;
> see below for non-Steam installs). World saves are stored as binary `.wld`
> files in Git history, which is fine for casual playthroughs; start a fresh
> repo if history ever grows too large.

## Everyday playing

- **Play.bat** — pick a world, pull the latest version, sync mods, take the
  lock, and launch tModLoader.
- **Upload.bat** — run this **after** you finish. Uploads your changes and
  releases the lock so the next person can play.
- **Download.bat** — grab a world (and take the lock) without launching the game.

## Sharing a new world

When you want to start a new shared world for your friends, register it once:

- **AddWorld.bat** — drag a `.wld` file onto it, **or** double-click it and paste
  a path or URL when asked.

From the terminal you can also pass arguments:
```powershell
.\addworld.ps1 "C:\path\to\MyWorld.wld"            # name = MyWorld
.\addworld.ps1 "C:\path\to\MyWorld.wld" Eldoria    # custom share name
.\addworld.ps1 "https://example.com/MyWorld.wld"   # download from a URL
```
Adding a world also captures your current mods (the `.tmod` files **and** the
enabled-mod list), so everyone who downloads it gets exactly the same setup.

## Removing a shared world

- **RemoveWorld.bat** — pick a world and remove it from the shared repo. It asks
  you to type the world name to confirm, refuses if someone else holds the lock
  (use `-Force` to override), and prunes any mod files no longer used by another
  world. Your local `.wld` copy in tModLoader is left alone.

## Mods — fully synced, no Workshop steps

TerraShare syncs the actual mod files, so friends don't have to hunt for anything
on the Steam Workshop (and custom / sideloaded mods work too):

- The `.tmod` files live in `mods/` in the repo (shared across all worlds).
- Each world stores its own `enabled.json` — which mods are turned **on** for it.
- **Download/Play** installs all `mods/*.tmod` into tModLoader and enables exactly
  the set that world uses.
- **Upload** copies any new/updated `.tmod` for the enabled mods back into the repo.

So if you add or update a mod, just play and upload — everyone gets it next time
they download. (Mods are global in tModLoader, so installing the shared set is
harmless; only each world's `enabled.json` decides what's active.)

- **SyncMods.bat** — push your currently-enabled mods (and any version updates)
  into the shared repo *without* playing a world. Handy after installing a new
  mod. Mods from the Steam Workshop are pulled in automatically too.

## Important rules

1. **Always run `Upload.bat` after playing.** Otherwise the lock stays under your
   name and nobody else can play that world.
2. One person per world at a time. Different worlds can be played in parallel.

## Not launching through Steam?

If your tModLoader isn't installed via Steam, open `play.ps1` and replace the
launch line with the path to your start file, e.g.:
```powershell
Start-Process "C:\path\to\tModLoader\start-tModLoader.bat"
```

## Worlds / mods in a different folder?

By default the scripts look here:
```
%USERPROFILE%\Documents\My Games\Terraria\tModLoader\Worlds
%USERPROFILE%\Documents\My Games\Terraria\tModLoader\Mods
```
If yours differ, edit the `$WorldsDir` / `$ModsDir` variables at the top of
`lib.ps1`.

## How it's laid out

```
mods/
  *.tmod                  # shared mod files (union of all worlds)
worlds/
  <world-name>/
    <world-name>.wld      # the world file (keeps its real tModLoader name)
    enabled.json          # which mods are enabled for this world
    LOCK                  # who currently holds the lock (empty = free)
```

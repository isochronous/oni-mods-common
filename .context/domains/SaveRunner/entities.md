---
doc_id: doc-7a645eec8560
description: "SaveRunner's entities: SaveRunnerMod, Runner and its members, each Harmony patch in Patches.cs, RunBehaviour and FridgeProbe, Invoke-SaveRun.ps1 and its parameters, files read and written, business rules, code paths and run state transitions"
applies_to:
  - "tools/SaveRunner/*.cs"
  - "tools/SaveRunner/*.ps1"
  - "tools/SaveRunner/*.csproj"
  - "tools/SaveRunner/*.yaml"
---
# SaveRunner domain

## Overview
**Id:** blk-a0e41250aa34  
**Tags:** activation-guard, save-files, mod-loadout, probe

SaveRunner loads a save in the real game with nobody at the keyboard, runs the colony for a number of game seconds with all saving blocked, records readings once per game second and quits. It exists to reproduce an in-game observation from a player's save, with and without a mod, under real sim behaviour and the player's own mod loadout. Two parts: a development mod (`SaveRunner`, inert unless the game starts with `--saverun=FILE`) and a launcher (`Invoke-SaveRun.ps1`). It is not published to the Workshop.

## Key Entities
**Id:** blk-6e0fb1c00ac7

### SaveRunnerMod
**Id:** blk-ca4d28981335  
**Tags:** mod-entry-point, command-line, crash-dialog, harmony-patching  
**Description**: the mod's entry point (`UserMod2`). Reads the command line at load; when a run is on it sets the crash-reporter flags and installs quit tracing.  
**Location**: `Mod.cs`  
**Relationships**: calls `Runner.ReadCommandLine`; traces `App.Restart` and `Application.Quit` through `TracePatch`/`TraceQuit`; the Harmony patches in `Patches.cs` are applied by `base.OnLoad`.

### Runner
**Id:** blk-b5fe6721e0d5  
**Tags:** command-line, run-result  
**Description**: the command line and state of one run, and the way it ends.  
**Location**: `Runner.cs`

| Member | Description |
|--------|-------------|
| `Active` | true when `--saverun=FILE` was given |
| `SavePath`, `Seconds`, `Speed`, `Probe`, `OutFile`, `TimeoutSeconds` | the options |
| `Started`, `Finished` | load requested; run ended |
| `StartedAt`, `MenuSeenAt` | real-time marks (`MenuSeenAt` is -1 until the main menu appears) |
| `Finish(status, detail)` | writes the status line, quits |

### Patches
**Id:** blk-4905afd4b039  
**Tags:** harmony-patching, activation-guard, watchdog, save-files  

**Description**: the Harmony patches, each a no-op unless `Runner.Active`.  
**Location**: `Patches.cs`

| Patch | Target | Does |
|-------|--------|------|
| `MainMenu_OnSpawn_Patch` | `MainMenu.OnSpawn` | notes when the menu appeared |
| `App_LateUpdate_Patch` | `App.LateUpdate` | four seconds after the menu: checks the file exists and calls `LoadScreen.DoLoad(path)`; also the real-time timeout watchdog |
| `Game_OnSpawn_Patch` | `Game.OnSpawn` | adds `RunBehaviour` to the Game object once the colony is up |
| `SaveLoader_Save_Patch` | `SaveLoader.Save(string, bool, bool)` | skips the save and returns the filename |
| `Manager_MatchFootprint_Patch` | `KMod.Manager.MatchFootprint` | reports a match, so no "mod differences" dialog (it pauses the game) |
| `Manager_Report_Patch` | `KMod.Manager.Report` | logs the mod events under the runner tag and clears them, so no "mod events" dialog |
| `GameFlowManager_CheckForGameOver_Patch` | `GameFlowManager.StatesInstance.CheckForGameOver` | skips the check, so a save with no Duplicants (the TestRunner fixtures) never shows the "colony lost" screen, which pauses the game |
| `App_Quit_Patch` | `App.Quit` | logs who quit, with a stack when it was not the runner |

### RunBehaviour
**Id:** blk-1f9288a97c7a  
**Tags:** probe

**Description**: a `MonoBehaviour` on the Game object for one run. Unpauses and sets the speed on its first update (a loaded save starts paused), and unpauses again with a log line whenever the game is paused during the run, so a modal screen, an alarm or an event sequence cannot hold the run until the timeout. Accumulates scaled frame time as game seconds, samples the probe once per game second, ends the run at `Runner.Seconds`.  
**Location**: `RunBehaviour.cs`  
**Relationships**: owns the CSV `StreamWriter` for `fridges`; calls `FridgeProbe.Sample`, or `MemoryProbe.Begin`/`Sample`/`End` for `memory` (which owns its own writers); ends through `Runner.Finish`.

### FridgeProbe
**Id:** blk-043bf2a0945a  
**Tags:** probe

**Description**: the `fridges` probe. For every building with a `RefrigeratorController.Def` and every item in its `Storage`, writes controller state, powered state, whether No Magic Fridges' `FridgeThermostat` is on the building, the def's setpoint, the cell's temperature, element and mass, and per item its element, mass, temperature, `SimTemperatureTransfer` surface area and ground-transfer scale, whether that component is enabled, its sim handle and `deltaKJ`.  
**Location**: `RunBehaviour.cs`

### Invoke-SaveRun.ps1
**Id:** blk-3eb75b734c83  
**Tags:** game-launch, mod-loadout, command-line

**Description**: the launcher. Copies the save into the run folder, rewrites `mods.json` for the run, starts the game through Steam, waits for it to quit, restores `mods.json`, prints the status.  
**Location**: `Invoke-SaveRun.ps1`

| Parameter | Description |
|-----------|-------------|
| `-Save` | the `.sav` to load (required) |
| `-Seconds`, `-Speed` | game seconds (default 60) and speed 1 to 3 |
| `-Probe` | `fridges`, `memory` or none; `memory` defaults to 300 game seconds at speed 3 with a 1800 s timeout when those are not given, and moves SaveRunner to the top of the run's `mods.json` |
| `-With`, `-Without`, `-Only` | mods to add or remove for the run; `-Only` runs SaveRunner plus `-With` alone |
| `-TimeoutSec`, `-Label`, `-OutDir`, `-SteamExe`, `-AppId` | real-time limit (900), run-folder prefix, output root, Steam path, game app id (457140) |

### Files it reads and writes
**Id:** blk-2c721000393a  
**Tags:** save-files, mod-loadout, probe, run-result

| File | Direction | Purpose |
|------|-----------|---------|
| the save | read | copied to `runs/<Label>-<stamp>/colony.sav`; the original is never opened by the game |
| `Documents\Klei\OxygenNotIncluded\mods\mods.json` | read, write, restored | the loadout: current mods, plus SaveRunner and `-With`, minus `-Without`; backup at `mods.json.saverun-backup` |
| `kplayerprefs.yaml` | read | tells whether the game is in Spaced Out mode so `enabledForDlc` is set to match |
| `probe.csv` | written by the game | `fridges`: one row per item per game second, or one row for an empty fridge; `memory`: one row per reading from boot to the end of the run; written only when `--saverun-probe` is given (the launcher always passes `--saverun-out`) |
| `probe-modload.csv` | written by the game (`memory`) | one row per mod per loading pass: time and memory deltas, new textures and kanims |
| `probe-snapshot.csv` | written by the game (`memory`) | the end-of-run census: summary, per mod, per assembly, per type, the 300 largest textures, loaded bundles |
| `probe.csv.status` | written by the game | one JSON line when the run ends |
| `Player.log` | copied | into the run folder after the game exits |

## Business Rules
**Id:** blk-ae74a2604bba  
**Tags:** activation-guard, save-files, mod-loadout, game-launch

- Without `--saverun` the mod changes nothing.
- Nothing is saved while a run is on: `SaveLoader.Save` is skipped, and the game opens a copy of the save.
- The game's mode (base game or Spaced Out) is left as it is; the save has to be from the current mode.
- Mod Profile Manager (Workshop 2854869130) and its Light addon (3281716506) restart the game when a save loads with a different mod list, which a run always has; disable them with `-Without 2854869130,3281716506`.
- The save path travels through Steam's command line, so the copy is named `colony.sav` in a folder without spaces.
- The launcher refuses to start when the game is already running.

## Key Code Paths
**Id:** blk-d8b4ef45566a  
**Tags:** game-launch, harmony-patching, probe, run-result

- **Start**: `Invoke-SaveRun.ps1` builds the arguments and runs `steam.exe -applaunch 457140 --saverun=...`; the game loads the mod, `SaveRunnerMod.OnLoad` reads the arguments. See `Mod.cs`, `Runner.cs`.
- **Load**: `MainMenu.OnSpawn` postfix notes the time; the `App.LateUpdate` postfix calls `LoadScreen.DoLoad` four seconds later. See `Patches.cs`.
- **Run**: `Game.OnSpawn` postfix adds `RunBehaviour`; it samples each game second and finishes at the time limit. See `RunBehaviour.cs`.
- **End**: `Runner.Finish` writes the status line and quits; the launcher sees the process exit, copies `Player.log`, restores `mods.json`. See `Runner.cs`, `Invoke-SaveRun.ps1`.

## State Transitions
**Id:** blk-bafa30d4781e  
**Tags:** run-result, watchdog

| State | Transitions To | Trigger |
|-------|---------------|---------|
| inactive | waiting for menu | `--saverun` given |
| waiting for menu | loading | four seconds after the menu appeared (`Runner.Started`) |
| waiting for menu | finished (`no-save`) | file not found |
| loading | running | `Game.OnSpawn`, `RunBehaviour` added |
| running | finished (`done`) | game seconds reached |
| running | finished (`runner-error`) | exception in `RunBehaviour.Update` |
| waiting for menu, loading or running | finished (`timeout`) | real time since the command line was read passes `TimeoutSeconds` before the run finishes |

## Related
**Id:** blk-bf1ccef2e930

- See also: [glossary](glossary.md)
- Governed by: [naming conventions](../../standards/naming-conventions.md)

## Memory probe
**Id:** blk-b1529432eecc

`memory` measures where a modded game's memory goes. `MemoryProbe.Start` runs from `SaveRunnerMod.OnLoad`, before any other mod's DLL loads, and writes `boot` readings until the main menu; then readings around the save load and once per game second of the run; `MemorySnapshot` writes the census after `run-end-gc`. Each reading has the process commit (`PrivateUsage`, by `K32GetProcessMemoryInfo`), working set, Mono used and reserved heap, `GC.GetTotalMemory`, Unity's allocated and reserved native memory, `ProfilerRecorder` graphics counters, `Texture.currentTextureMemory` and the machine-wide commit charge and limit.

The game loads mods in `mods.json` order: `KMod.Manager.Load(content)` walks the list calling `Mod.Load` one mod at a time for each pass (DLL, Strings, Translation, LayerableFiles from `Global.Awake`; Animation later from `Assets`), and the DLL pass loads a mod's assemblies and runs its `UserMod2.OnLoad`. So the launcher puts SaveRunner first for `memory`, and `MemoryProbe.Start` patches `KMod.Mod.Load`, `KMod.Mod.PostLoad` and `KMod.Manager.Load` by hand to take a reading before and after every other mod's every pass. It logs a warning if any enabled mod's DLL was loaded before it.

A release player gives no per-type native or managed sizes: texture and mesh sizes in the snapshot are estimates from format, dimensions and mips; managed memory is attributed to a mod only by when it was allocated; native memory outside Unity's allocators (the sim DLL, FMOD, the graphics driver) is only the commit minus the Unity and Mono figures. Mod kanim textures stay readable, so they cost their size twice (CPU copy and GPU copy).

First use (OM-016, 2026-11-12, The Aftermath v009, stock game): 156 mods 20.7 GB commit against 12.3 GB with none, flat after 150 game seconds; the Animation pass alone added 4.4 GB.

## Which build a run uses
**Id:** blk-6f03dee1de25  
**Tags:** mod-build

Building SaveRunner deploys it to `Documents\Klei\OxygenNotIncluded\mods\local\SaveRunner`, and the game loads that copy, so a run uses whichever checkout built SaveRunner last. With two checkouts (a worktree beside `common/`), rebuild from the checkout under test right before the run and compare the hash of `bin\Release\SaveRunner.dll` with the deployed `SaveRunner.dll`.

## Runs on a player's own colony
**Id:** blk-3dbfa4c90652

- `Documents\Klei\OxygenNotIncluded` can be a symlink to another folder (on Jeremy's machine, `OxygenNotIncluded.live`; an older `OxygenNotIncluded.APP` copy beside it is stale). Read saves, `mods.json` and `mods\Steam\<id>` through the link, and never from a sibling copy.
- With `-Runtime Moono`, a Moono launcher window set to show at start can take the launch over: OniMoono exits 0 within a few minutes and writes no `moono.log`. That run never reached the save. Report it and wait for the launcher to be turned off; do not relaunch in a loop.
- To run a patched build of a Workshop mod instead of the Workshop copy, deploy the build to a new folder under `mods\local` and pass it in `-With` and the Workshop id in `-Without`. The launcher's own `mods.json` restore covers both, and the `mods\Steam\<id>` folder is never touched (OM-024 runs 3 and 4).
- The game writes nothing to its log when an item is held twice or a rail packet is over capacity; a probe mod that logs object ids at `Storage.Store`, `Pickupable.TryAbsorb` and the rail's `AddPickupable`/`RemovePickupable` is what shows it.

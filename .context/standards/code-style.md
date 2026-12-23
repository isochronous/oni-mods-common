---
tags: code-style
doc_id: doc-1c6f67388f36
description: "Code style for each tool in tools/, one section per tool: C# and PowerShell formatting, toolchain, file layout, Harmony patches, private game members and comments"
---

# Code Style Guide

One section per tool; each section applies to its own tool's folder and holds that tool's rules.

## ModCheck
**Id:** blk-043cf2a2d72a  
**Applies to:** `tools/ModCheck/**`

### Formatting
**Id:** blk-59184ca785a3

ModCheck is one file, `Program.cs`, and one project file, `ModCheck.csproj`.

- Tabs, one per level, in `Program.cs`, the same as the mod sources. The csproj uses two spaces.
- Opening brace on its own line (Allman) for the class, methods and multi-line blocks. A body of one short statement goes on the next line without braces (`if (args.Length < 2)` and the `continue` guards in `Main`).
- No line length limit. Long conditions and calls wrap after an operator or argument with the continuation indented one tab (`const BindingFlags all = ...` in `Program.cs`).
- The repository has no `.editorconfig`. TODO(owner): decide whether to add one recording tabs and brace placement for all of `common/`.

### Language and Toolchain
**Id:** blk-3d0e75841249  
**Tags:** tool-build, runtime-mismatch

- C# 9 (`LangVersion` 9.0) on .NET 8 (`TargetFramework` net8.0), `OutputType` Exe. The project does not import `common/oni-mod.props`: it is a console program, not a mod, and has no game references at build time.
- ModCheck must run on .NET 8 or later, never .NET Framework. The game's interfaces use default interface methods, which the desktop CLR rejects and CoreCLR accepts, as does the game's Mono runtime. The header comment of `Program.cs` says so; keep it when the file changes.
- No NuGet packages. The code uses only `System`, `System.IO`, `System.Reflection` and `System.Runtime.CompilerServices`.

### Imports
**Id:** blk-d831aad7e6ca

`using` directives sit at the top, alphabetical, with no blank lines between them (`System`, `System.IO`, `System.Reflection`, `System.Runtime.CompilerServices`). No aliases and no global usings.

### Structure
**Id:** blk-224789a75291

- A single `internal static class Program` holds `Main` and its private static helpers (`Report`, `AllMethods`, `Unwrap`). Helpers are `private static` and sit below `Main`.
- There are no instances and no shared state: the failure and warning counters are locals of `Main` passed to `Report` by `ref`.
- A new check goes in as another loop body in `Main` or another helper beside the existing ones, and reports through `Report` so the failure and warning counts stay accurate.

### Comments
**Id:** blk-9bbfb0a9ecda  
**Tags:** runtime-mismatch

- A block comment at the top of `Program.cs` says what the tool verifies, why it needs .NET 8, and the usage line. Update it with any behaviour change.
- Comments inside the code give the reason for a rule, which is the runtime difference between the check host (CoreCLR) and the game's Mono: why `BeginInvoke` and `EndInvoke` are skipped on delegates, why the `ECall` message is a warning. No comments that restate the code.
- Console strings are plain text; the summary line uses an em dash (`runtime-mismatch artifacts, fine in-game`).

### Related
**Id:** blk-a530d607ccfd

- See also: [error handling](error-handling.md)
- See also: [naming conventions](naming-conventions.md)

## SaveRunner
**Id:** blk-fb8267f29942  
**Applies to:** `tools/SaveRunner/**`

### Formatting
**Id:** blk-9a324aa6540e

#### Indentation
**Id:** blk-2ac58ee6eb93

- Tabs, one per level, in every `.cs` file (`Mod.cs`, `Patches.cs`, `Runner.cs`, `RunBehaviour.cs`).
- Four spaces in `Invoke-SaveRun.ps1`; two spaces in `SaveRunner.csproj` and the yaml files.

#### Braces
**Id:** blk-8de1cb25887c

- Opening brace on its own line (Allman) for namespaces, types, members and multi-line blocks.
- A body of one short statement goes on the next line without braces (`if (!Runner.Active)` followed by `return;` in `Mod.cs`).
- A `switch` case with one short statement stays on one line (`ReadCommandLine` in `Runner.cs`).

#### Line Length
**Id:** blk-459605aea8ce

- No limit and no `.editorconfig`. Long log lines wrap before a `+` with the continuation indented one tab (the start-up `Debug.Log` in `Mod.cs`).

### Language and Toolchain
**Id:** blk-545208d8763a  
**Tags:** mod-build

- C# 9 on .NET Framework 4.8 (`common/oni-mod.props`: `LangVersion` 9.0, `TargetFramework` net48), built against the game's own assemblies through `common/oni-mod.targets`.
- `SaveRunner.csproj` imports the props, sets `AssemblyName`, `RootNamespace` and `Version`, then imports the targets. A successful build deploys the mod to `Documents\Klei\OxygenNotIncluded\mods\local\SaveRunner`.
- The tool is a mod (`mod.yaml`, `mod_info.yaml`, `SaveRunnerMod : UserMod2`) plus one PowerShell launcher. PowerShell is run with `pwsh`.
- Namespace blocks, not file-scoped namespaces.

### Layout
**Id:** blk-233f0aed6e04  
**Tags:** probe

One concern per file, all in the tool's folder:

| File | Holds |
|------|-------|
| `Mod.cs` | `SaveRunnerMod`: reads the command line at load, sets the crash-reporter flags, traces who quits; starts the memory probe when `--saverun-probe=memory` |
| `Runner.cs` | `Runner`: static command-line state, `ReadCommandLine`, `Finish` |
| `Patches.cs` | the Harmony patch classes |
| `RunBehaviour.cs` | `RunBehaviour` (the per-frame driver) and `FridgeProbe` |
| `MemoryProbe.cs` | `MemoryProbe`: the memory time series from boot, the per-mod load hooks, process counters by P/Invoke |
| `MemorySnapshot.cs` | `MemorySnapshot`: the end-of-run census of Unity objects, textures and bundles |
| `Invoke-SaveRun.ps1` | the launcher; dot-sources `../TestRunner/GameProcess.ps1` for `Get-GameProcess -Marker '--saverun'` (the game is `OxygenNotIncluded`, or an oni-moono `OniMoono` started with the `--saverun` arguments; `-Any` for the open-game refusal) |

A new probe sampled only during the run is a static class beside `FridgeProbe` with a `Sample(int t, StreamWriter writer, bool toLog)` method, a branch in `RunBehaviour.Begin` for its CSV header and one in `RunBehaviour.Sample`, and an entry in the launcher's `-Probe` `ValidateSet`. A probe that must record before the colony exists, as `memory` does from the mod's `OnLoad`, lives in its own file, owns its writers, and is closed by `Runner.Finish` so it flushes on every status.

### Inert Without the Argument
**Id:** blk-969f0779ab20  
**Tags:** activation-guard

Every patch and hook starts with `if (!Runner.Active) return` (or the equivalent). The mod must stay installed and change nothing when the game starts without `--saverun`. `SaveRunnerMod.OnLoad` returns before patching the quit traces when `Runner.Active` is false.

### Harmony Patches
**Id:** blk-fa011f2987f3  
**Tags:** harmony-patching, exception-handling

- One static class per patched method, with `[HarmonyPatch(typeof(X), "Method")]` or `nameof` when the member is public, and a `Prefix` or `Postfix` inside (`Patches.cs`).
- The overload is pinned by parameter types when the method has several (`SaveLoader.Save(string, bool, bool)`).
- Private members are named by string; a patch that could be missing on another game build is applied by hand inside try/catch (`SaveRunnerMod.TracePatch`).

### Comments
**Id:** blk-9fd4a51454ee  

- Types and patch classes get a `///` summary that says what the code is for and, where a bug shaped it, what went wrong: the four-second menu settle in `Patches.cs`, the crash dialog in `Mod.cs`.
- Command-line options are documented in the `///` summary of `Runner`, in the launcher's comment-based help and in `README.md`; change all three together.
- No commented-out code.

### Related
**Id:** blk-41f957f9abf7

- See also: [error handling](error-handling.md)
- See also: [naming conventions](naming-conventions.md)

## TestRunner
**Id:** blk-ec0c86d568a6  
**Applies to:** `tools/TestRunner/**`

### Formatting
**Id:** blk-a5a05cca59dd

#### Indentation
**Id:** blk-48bf49a3a8d9

- Tabs, one per level, in every `.cs` file, including `Kit/`.
- Four spaces in every `.ps1` in the tool; two spaces in `TestRunner.csproj` and the yaml files.

#### Braces
**Id:** blk-d5d494815e7f

- Opening brace on its own line (Allman) for namespaces, types, members and multi-line blocks.
- A body of one short statement goes on the next line without braces (`if (!Session.Active)` followed by `return;` in `Mod.cs`).
- A `switch` case with one short statement stays on one line (`Session.ReadCommandLine`).

#### Line Length
**Id:** blk-c5dee5000810

- No limit and no `.editorconfig`. Long log lines wrap before a `+` with the continuation indented one tab (the start-up `Debug.Log` in `Mod.cs`).

### Language and Toolchain
**Id:** blk-827b53b95cbe  
**Tags:** mod-build

- C# 9 on .NET Framework 4.8, built against the game's assemblies (`common/oni-mod.props` and `oni-mod.targets`). `TestRunner.csproj` sets `ReferenceUnityUI` and references `UnityEngine.ScreenCaptureModule` for `t.Screenshot`.
- The tool is a mod (`mod.yaml`, `mod_info.yaml`, `TestRunnerMod : UserMod2`) and also a library: a mod's test project references `TestRunner.csproj` for the kit. A successful build deploys it to `Documents\Klei\OxygenNotIncluded\mods\local\TestRunner`.
- Two namespaces: `Isochronous.TestRunner` for the harness (the code that runs a session) and `Isochronous.TestKit` for what a test author uses (`Kit/`: the test context, assertions, attributes, dupes, tools, world helpers). Harness types a test may touch are public; the rest is `internal`.
- Namespace blocks, not file-scoped namespaces. PowerShell is run with `pwsh`.

### Layout
**Id:** blk-3eafd0a33a08

| Path | Holds |
|------|-------|
| `Mod.cs` | `TestRunnerMod`: command line at load, crash-reporter flags, assembly resolve, quit tracing |
| `Session.cs` | `Session` (command line, test discovery, results, live-session queue), `TestCase`, `TestResult`, `Json` |
| `TestBehaviour.cs` | the driver that steps each test, `LogCapture` |
| `Patches.cs` | the Harmony patches |
| `Harness.cs` | the global switches a run throws |
| `FixtureArea.cs` | choosing and clearing the test area |
| `Worldgen.cs` | tests in a generated world |
| `Reflect.cs` | the private game members the kit and tests touch |
| `Diagnostics.cs` | opt-in grid-mark tracing |
| `Kit/` | the test kit |
| `Invoke-OniTests.ps1`, `Watch-OniGame.ps1` | launcher and warden |
| `ModConfig.ps1`, `GameMode.ps1`, `GameProcess.ps1` | helpers dot-sourced by the launcher and warden: mod config backups, the game mode and save pointer, and the game process. `GameProcess.ps1` finds the game (`Get-GameProcess`: `OxygenNotIncluded`, or an oni-moono `OniMoono` whose command line holds `-Marker`, default `--onitest-`; `-Any` counts every game for the checks that refuse a launch while one is open, leaving out Moono's `--crash-watch` process) and holds the direct Moono launch: `Get-MoonoExe`, `Get-MoonoArgumentLine` (`--log FILE`, then `--game-arg ARG` per game argument), `Get-MoonoStreamPaths`, `Wait-MoonoGame`, `Get-MoonoExitCode` / `Get-MoonoExitText`, `Stop-MoonoLaunch`, `Copy-FreshLog`, `Get-LogRuntime`, `Get-LiveMoonoLog`. SaveRunner, WorldgenDriver and ModTest dot-source `GameProcess.ps1` from here too, by a path relative to their own folder |
| `fixtures/` | fixture saves and their README |

### Inert Without the Argument
**Id:** blk-2fc671d7925c  
**Tags:** activation-guard

Every patch starts with `if (!Session.Active) ...`. `Session.Active` is true only with both `--onitest-dir` and `--onitest-save`. The mod stays installed and changes nothing in a normal game session.

### Harmony Patches
**Id:** blk-bb5bf3709593  
**Tags:** harmony-patching, game-update-compatibility

- One static class per patched method, named `<Type>_<Method>_Patch`, with `Prefix` or `Postfix` (`Patches.cs`); trace patches in `Diagnostics.cs` are named `_Trace`.
- Overloads are pinned by parameter types (`BuildingDef.TryPlace` in `Diagnostics.cs`).
- A patch that might not exist on another game build is applied by hand in try/catch (`TestRunnerMod.TracePatch`).

### Private Game Members
**Id:** blk-7ca12f96cdb9  
**Tags:** reflection

The kit and the tests reach game internals only through `Reflect.cs`: a `public static readonly FieldInfo` per member from `AccessTools`, with a `///` summary saying what it is for, and a line in `Reflect.SelfCheck()`. `FieldInfo` is used and `FieldRefAccess` is not, because a `FieldRef` dynamic method cannot be built on the CoreCLR host that ModCheck runs on.

The harness has two exceptions. `Worldgen.cs` reads `CharacterSelectionController.proceedButton` and `WattsonMessage.button` with its own `AccessTools.Field` calls (`ProceedButton`, `WattsonButton`), and `SelfCheck` does not list them. `Mod.cs` resolves `App.Restart` and `Application.Quit` with `AccessTools.Method` for the quit trace, applied by hand through `TracePatch`. TODO(owner): move the two `Worldgen.cs` fields into `Reflect.cs` and `SelfCheck`.

### Comments
**Id:** blk-2536019dd87f

- Types, patches and switches get a `///` summary giving the purpose and, where a failure shaped the code, what failed (the settle before a reload in `TestBehaviour`, the focus patches in `Patches.cs`).
- Options are documented in three places that change together: the `///` summary of `Session`, the launcher's comment-based help and `README.md`.
- Kit members that a test author calls carry a summary written for that author.
- No commented-out code.

### Related
**Id:** blk-657b3eb1a17f

- See also: [error handling](error-handling.md)
- See also: [naming conventions](naming-conventions.md)

## StringsTemplate
**Id:** blk-97608d90fbc2  
**Applies to:** `tools/Translations/StringsTemplate/**`

StringsTemplate is one C# file, `tools/Translations/StringsTemplate/Program.cs`, plus its project file. These are the conventions that file follows.

### Formatting
**Id:** blk-e0236b53a4c4

#### Indentation
**Id:** blk-81781ba21fec

- Tabs, one per level, in `Program.cs`.
- `StringsTemplate.csproj` uses two spaces.
- No `.editorconfig` or formatter is configured. TODO(owner): record the tab and brace rules in an `.editorconfig` if editors should enforce them.

#### Line Length
**Id:** blk-6ae96e09b047

- No limit. Long conditions and message strings stay on one line (the `Console.WriteLine` summary in `CheckPo` is the longest); a long concatenation breaks before a `+` and the continuation indents one tab.

#### Braces
**Id:** blk-32bcfa6795e4

- Opening brace on its own line (Allman) for types, methods and multi-line blocks.
- A body of one short statement goes on the next line without braces:

```csharp
foreach (string po in Directory.GetFiles(translationsDir, "*.po").OrderBy(p => p))
	problems += CheckPo(po, entries);
```

### Language and Toolchain
**Id:** blk-0c006bb6c374  
**Tags:** tool-build

- C# 9 (`LangVersion` 9.0) on .NET 8 (`net8.0`), `OutputType` Exe, `Nullable` disabled. It runs on .NET 8, not on the game's .NET Framework 4.8, so it does not import `common/oni-mod.props`.
- No `ImplicitUsings`: every namespace is imported by hand.
- No NuGet packages. It loads the mod DLL and the game's assemblies by reflection at run time (`Assembly.LoadFrom`), so it carries no compile-time reference to either.
- One file, one `internal static class Program`, no namespace. A nested `private sealed class Entry` holds a key and its English text.
- Build: `dotnet build tools/Translations/StringsTemplate -c Release`, giving `bin/Release/net8.0/StringsTemplate.dll`, the path `tools/Translations/translations.py` runs.

### Imports/Includes
**Id:** blk-c3be4d343981

`using` directives sit at the top of the file in one block with no blank lines, alphabetical with `System` first:

```csharp
using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Reflection;
using System.Text;
using System.Text.RegularExpressions;
```

### Comments
**Id:** blk-07518595d112

#### When to Comment
**Id:** blk-95ee88720bc2

- A `//` block at the top of `Program.cs` states what the tool does, its command line and its exit code. Keep it in step with `Main`.
- A `///` summary goes on a helper whose rule comes from the game and is not obvious from the code: `Escape` ("the escaping the game's reader undoes"), `ReadPo` (parsed the way `Localization.GetParameter` does it) and the `Parameters` regex ("the game's rule: the set of distinct {...} tokens must be the same").
- Say why a check exists, citing the game behaviour it mirrors, not what the line does.

#### When NOT to Comment
**Id:** blk-1ed6f4eb6519

- Do not comment obvious code or leave commented-out code.
- TODO(owner): `ReadPo` carries two stacked `<summary>` blocks, the first a one-line leftover of the second; drop the first.

### Control Structures
**Id:** blk-5ff9e7024b0c  
**Tags:** exit-codes, console-output

- `Main` returns early with an exit code for usage and fatal setup errors, then runs the checks in order and returns 0 or 1.
- Check methods return an `int` count of problems and print each one as they find it; `Main` adds the counts up (see `error-handling.md`).
- LINQ is used for sorting, filtering and set building (`entries.Sort`, `OrderBy`, `Select`, `HashSet`); explicit `foreach` loops where a loop prints or counts.
- Output is built with string concatenation, not interpolation or `string.Format`.

### Related
**Id:** blk-b753901f3854

- See also: [error handling](error-handling.md), [naming conventions](naming-conventions.md)

## WorkshopUpload
**Id:** blk-ca9f555b674e  
**Applies to:** `tools/WorkshopUpload/**`

WorkshopUpload is one C# file, `tools/WorkshopUpload/Program.cs`, plus its project file, `steam_appid.txt` and Valve's `steam_api64.dll`. These are the conventions that file follows.

### Formatting
**Id:** blk-8a4e964038bc

#### Indentation
**Id:** blk-4da09c2f1ccd

- Tabs, one per level, in `Program.cs`.
- `WorkshopUpload.csproj` uses two spaces.
- No `.editorconfig` or formatter is configured. TODO(owner): record the tab and brace rules in an `.editorconfig` if editors should enforce them.

#### Line Length
**Id:** blk-9f9a27861784

- No limit. Usage strings and `Console.WriteLine` calls stay on one line; a long call breaks after an argument and the continuation indents one tab (the `PublishWorkshopFile` call in `Publish`).

#### Braces
**Id:** blk-29678b38623b

- Opening brace on its own line (Allman) for types, methods and multi-line blocks.
- A body of one short statement goes on the next line without braces (`if (cloudZip != null)` lines in `Update`).

### Language and Toolchain
**Id:** blk-c0c064d7a567  
**Tags:** tool-build, steamworks-api, steam-app-id

- .NET 8 (`net8.0`), `RuntimeIdentifier` win-x64, `SelfContained` false, `Nullable` disabled, `ImplicitUsings` enabled. `LangVersion` is not set, so the .NET 8 default (C# 12) applies; the file uses file-scoped `namespace WorkshopUpload;`, switch expressions and `using var`. It runs on .NET 8, not the game's .NET Framework 4.8, so it does not import `common/oni-mod.props`.
- Steamworks.NET 2024.8.0 from NuGet is the only package. The native `steam_api64.dll` next to it (Steamworks SDK 1.60 or newer, copied to the output) is Valve's; the game's own copy is too old for this wrapper.
- `steam_appid.txt` (content `636750`) is copied to the output and must stay next to the exe.
- Build: `dotnet build tools/WorkshopUpload -c Release`.

### Imports/Includes
**Id:** blk-13266dc4219e

- The only explicit directive is `using Steamworks;` at the top, followed by the file-scoped namespace. `System`, `System.IO`, `System.Collections.Generic` and `System.Threading` arrive through implicit usings; `System.IO.Compression.ZipFile` is written out in full where used.

### Comments
**Id:** blk-3bb9ad6f0f0a

#### When to Comment
**Id:** blk-f24e90f24a9f

- The `///` summary on `Program` is the tool's manual: every command with its arguments, the legacy-API rule, and what the uploaded zip must hold. Keep it in step with the `switch` in `Main`.
- `///` summaries on constants and helpers say why: `UploaderAppId` explains the app id choice, `UploadToCloud` explains the cloud file names.
- Record field findings with a date where they drive a rule (the 2026-10-08 note on `publish`).

#### When NOT to Comment
**Id:** blk-73fd567889db

- Do not comment obvious code or leave commented-out code.
- A `// ---- commands ----` rule separates the command methods from the helpers.

### Control Structures
**Id:** blk-9cef3a262ece  
**Tags:** exit-codes, command-line, console-output

- `Main` prints usage and returns 2 when there are no arguments, before touching Steam; it then initialises Steam and dispatches with a `switch` on `args[0]` inside `try`/`finally`. An unknown command and the argument checks of `update` and `publish` return 2 inside the `try`.
- Each command is a `private static int` method returning its exit code; early `return 1` or `return 2` on the first failed step.
- `switch` expressions map option strings to enums (`ParseVisibility`).
- Output uses string interpolation (`$"..."`).

### Related
**Id:** blk-2ba6b12a38af

- See also: [error handling](error-handling.md), [naming conventions](naming-conventions.md)

## WorldgenDriver
**Id:** blk-4137c019f678  
**Applies to:** `tools/WorldgenDriver/**`

WorldgenDriver is two programs in one folder: a development-only game mod in C# (`Mod.cs`, `Patches.cs`, `Driver.cs`) and the PowerShell launcher that drives it (`Invoke-Worldgen.ps1`). Each follows its own conventions below.

### Formatting
**Id:** blk-ceea1fc9e82a

#### Indentation
**Id:** blk-6e1063014054

- C#: tabs, one per level.
- PowerShell: four spaces.
- `WorldgenDriver.csproj`: two spaces.
- No `.editorconfig` or formatter is configured. TODO(owner): record the tab and brace rules in an `.editorconfig` if editors should enforce them.

#### Line Length
**Id:** blk-2abe1f2873a7

- No limit in either language. Long log messages and `Finish(...)` calls stay on one line; the settings code in `Patches.cs` is the pattern.

#### Braces
**Id:** blk-d5016a3ddc0f

- C#: opening brace on its own line (Allman) for namespaces, types, methods and multi-line blocks; a body of one short statement goes on the next line without braces (`if (!Driver.Active) return;` guards).
- PowerShell: opening brace on the same line (`function Set-Mode([bool]$spacedOut) {`, `foreach (...) {`).

### Language and Toolchain
**Id:** blk-e794fe66eb73  

- The mod is C# 9 on .NET Framework 4.8 with the shared build files: `WorldgenDriver.csproj` imports `..\..\oni-mod.props` and `..\..\oni-mod.targets` (that is `common/`), sets `AssemblyName`, `RootNamespace` WorldgenDriver and `Version` 0.1.0, and a successful build deploys to `Documents\Klei\OxygenNotIncluded\mods\local\WorldgenDriver`.
- Mod metadata is `mod.yaml` (title, description, `staticID: "Isochronous.WorldgenDriver"`) and `mod_info.yaml` (`supportedContent: ALL`, `minimumSupportedBuild: 744825`, `version: 0.1.0`, `APIVersion: 2`). Keep `version` in the csproj and `mod_info.yaml` equal.
- One namespace, `WorldgenDriver`, in block form (no file-scoped namespace); no nullable reference types.
- The launcher is PowerShell 7 style script with `[CmdletBinding()]`, a typed `param()` block and `$ErrorActionPreference = 'Stop'`.
- Build: `dotnet build tools/WorldgenDriver -c Release`.

### Imports/Includes
**Id:** blk-70aed427b5a2

C# `using` directives sit above the namespace in one block, `System.*` first, then the rest alphabetically (`HarmonyLib`, `Klei.CustomSettings`, `KMod`, `ProcGen`):

```csharp
using System;
using HarmonyLib;
using Klei.CustomSettings;
using ProcGen;
```

`Invoke-Worldgen.ps1` dot-sources `../TestRunner/GameProcess.ps1` for `Get-GameProcess -Marker '--worldgen-'`: the game is `OxygenNotIncluded`, or an oni-moono `OniMoono` started with the `--worldgen-` arguments; `-Any` for the open-game refusal.

### Comments
**Id:** blk-7d17f388ee51

#### When to Comment
**Id:** blk-f87fd4025ee7

- `///` summaries on each patch class say what game moment it catches and why that hook (the `App.LateUpdate` watchdog: "the one per-frame hook that exists in every scene").
- The `///` summary on `Driver` lists every `--worldgen-*` command-line option; keep it equal to `ReadCommandLine`.
- The launcher has comment-based help (`.SYNOPSIS`, `.DESCRIPTION`, `.EXAMPLE`) at the top and a trailing `#` comment on each `param` that needs one.
- Say why (a rebuilt local mod is left "reinstall pending" and blocks the main menu), not what the line does.

#### When NOT to Comment
**Id:** blk-6243625bf041

- Do not comment obvious code or leave commented-out code.

### Control Structures
**Id:** blk-9b7318d348ff  
**Tags:** activation-guard, harmony-patching

- Every patch body starts with a guard that returns when the driver is idle:

```csharp
if (!Driver.Active)
	return;
```

- `Driver` is a static class holding all session state; patches call into it and hold none of their own.
- Mod startup is also guarded: `OnLoad` returns before `base.OnLoad(harmony)` when there is no `--worldgen` argument, so the patches are never applied and the mod can stay installed.
- The launcher uses `try`/`finally` around the session loop so backups are always restored.

### Related
**Id:** blk-2c1b228a8481

- See also: [error handling](error-handling.md), [naming conventions](naming-conventions.md)

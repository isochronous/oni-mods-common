---
tags: code-style
doc_id: doc-11ec6e7da420
description: "Naming for each tool in tools/, one section per tool: files, namespaces, types, patches, command-line options, launcher parameters, run folders and output fields"
---

# Naming Conventions

One section per tool; each section applies to its own tool's folder and holds that tool's rules.

## ModCheck
**Id:** blk-81aea3368166  
**Applies to:** `tools/ModCheck/**`

### Files and Directories
**Id:** blk-8ff7fead9871  
**Tags:** tool-build

- The tool lives in `common/tools/ModCheck`: `ModCheck.csproj` and `Program.cs`. The project, the assembly and the folder share the name `ModCheck`.
- The tool's knowledge lives in common's single node: `domains/ModCheck/` and the ModCheck sections of the standards.
- Build output goes to `bin/` and `obj/` (ignored by `common/.gitignore`).

### Code Naming
**Id:** blk-aa161d844e40

- Types, methods and parameters follow C# convention: PascalCase for types and methods (`Program`, `Report`, `AllMethods`, `Unwrap`), camelCase for parameters and locals (`managedDir`, `modDll`, `isDelegate`, `failures`).
- Local constants are camelCase too (`const BindingFlags all`).
- Methods start with a verb or name what they return: `Report`, `AllMethods`, `Unwrap`.
- Counters are plural nouns (`failures`, `warnings`) passed by `ref`.
- No `I` interfaces and no type prefixes; there is one class.

### Command Line
**Id:** blk-6bdab3ca51dd  
**Tags:** command-line

- Two positional arguments in a fixed order: the game's Managed directory, then the mod DLL. No options or flags.
- The mod DLL path is made absolute with `Path.GetFullPath` before use.

### Output Vocabulary
**Id:** blk-0902df8ac85c  
**Tags:** console-output

- Stages in a result line are the lowercase words `type` and `jit`; the loader failure is `loader`.
- Line prefixes are upper case: `OK`, `FAIL`, `WARN`. The final lines are `ALL CHECKS PASSED` or `<n> FAILURE(S)`.
- Types are printed by `Type.FullName`, methods by `Name` after the type, as `Namespace.Type.Method`.

### Related
**Id:** blk-d692513e0e50

- See also: [code style](code-style.md)

## SaveRunner
**Id:** blk-bab0d4910815  
**Applies to:** `tools/SaveRunner/**`

### Files and Directories
**Id:** blk-9f3b33d81a6e  
**Tags:** mod-build, run-result

- C# files are PascalCase and named for the main type they hold: `Mod.cs`, `Runner.cs`, `Patches.cs`, `RunBehaviour.cs`. `Patches.cs` holds every patch class.
- The launcher is `Invoke-SaveRun.ps1`, a PowerShell Verb-Noun name.
- The mod's folder, assembly (`SaveRunner`) and deployed folder (`mods\local\SaveRunner`) share one name. `mod.yaml` carries `staticID: "Isochronous.SaveRunner"`; the title is "Save Runner (dev tool)".
- Run output lives in `runs/<Label>-<yyyyMMdd-HHmmss>/` (ignored by `common/.gitignore`): `colony.sav`, `probe.csv`, `probe.csv.status`, `Player.log`.

### Code Naming
**Id:** blk-4cf0ed5fa17e  
**Tags:** harmony-patching, mod-entry-point, probe, logging

- Namespace `SaveRunner`; types PascalCase; locals and parameters camelCase; private fields camelCase with no prefix (`elapsed`, `samples`, `writer`).
- The mod class is `<Tool>Mod : UserMod2` (`SaveRunnerMod`).
- Patch classes are `<Type>_<Method>_Patch` (`MainMenu_OnSpawn_Patch`, `SaveLoader_Save_Patch`, `App_LateUpdate_Patch`), with methods named `Prefix` or `Postfix`.
- Run state is public static fields on `Runner` named for what they hold (`SavePath`, `Seconds`, `Speed`, `Probe`, `OutFile`, `TimeoutSeconds`); flags are `Active`, `Started`, `Finished`; times with a real-time meaning end in `At` (`StartedAt`, `MenuSeenAt`).
- A probe is a static class named `<Subject>Probe` (`FridgeProbe`) with a `Sample` method; the probe's name on the command line is the subject in lower case (`fridges`).
- Log tag: `Runner.Tag`, the string `[SaveRunner] `.

### Command Line and Launcher
**Id:** blk-5068e4f0855f  
**Tags:** command-line, game-launch, mod-loadout

- Game arguments are `--saverun` followed by `-<option>`, lower case, hyphen-separated, as `--saverun-seconds=N`. `--saverun=FILE` itself names the save. `Runner` reads `--key=value` and a bare `--key` as an empty value.
- Launcher parameters are PowerShell PascalCase (`-Seconds`, `-Speed`, `-Probe`, `-With`, `-Without`, `-TimeoutSec`, `-Label`, `-OutDir`, `-SteamExe`, `-AppId`). `-Seconds`, `-Speed`, `-Probe` and `-TimeoutSec` map straight to `--saverun-seconds`, `--saverun-speed`, `--saverun-probe` and `--saverun-timeout`. `-Save` becomes `--saverun=<copy of the save in the run folder>`, and the run folder, named from `-OutDir` and `-Label`, gives `--saverun-out=<run folder>/probe.csv`. `-With`, `-Without`, `-SteamExe` and `-AppId` configure only the launcher: the loadout, the Steam path and the app to launch.
- `-With` and `-Without` take local mod folder names or Workshop item ids, comma-separated.
- Probe names are lower case plurals of the thing sampled (`fridges`).

### CSV Columns
**Id:** blk-885a11539bd3  
**Tags:** probe

Header names are camelCase with units spelled in the name (`setpointC`, `cellTempC`, `massKg`, `deltaKJ`), sample time first as `t`. Each game second writes one row per item in a fridge, or one row for a fridge with no items.

### Related
**Id:** blk-8e408dfe956d

- See also: [code style](code-style.md)

## TestRunner
**Id:** blk-a3476ad49feb  
**Applies to:** `tools/TestRunner/**`

### Files and Directories
**Id:** blk-dbf5ebc0be89  
**Tags:** game-mode, save-files, live-session, mod-build

- C# files are PascalCase and named for the main type they hold (`Session.cs`, `Harness.cs`, `FixtureArea.cs`). `Patches.cs` holds every patch class; `Kit/` holds one file per kit area (`Dupes.cs`, `Tools.cs`, `World.cs`, `OniAssert.cs`, `TestContext.cs`, `Attributes.cs`, `SaveFile.cs`).
- Scripts use PowerShell Verb-Noun names: `Invoke-OniTests.ps1`, `Watch-OniGame.ps1`.
- The mod's folder, assembly (`TestRunner`) and deployed folder share one name. `mod.yaml` carries `staticID: "Isochronous.TestRunner"`; the title is "Test Runner (dev tool)".
- The launcher picks the fixture by the game's current mode: `fixtures/testbed-so.sav` for Spaced Out, `fixtures/testbed-base.sav` for base game. Only `testbed-so.sav` is supplied (it is tracked in common). A base-game run needs `testbed-base.sav` copied into `fixtures/` or a `-Fixture <path>` argument; without one the launcher throws `Fixture save not found`.
- Run folders are `runs/<label>-<yyyyMMdd-HHmmss>/` (ignored by `common/.gitignore`) holding `tests/`, `check/<Mod>/`, `fixture.sav`, `results.jsonl`, `results.jsonl.status`, `summary.txt`, `Player.log`, `mods.json.used`, `mods.json.real` and `artifacts/`. The label is short and names the work (`bs-cleanup`, `bs-bao`).
- The live session folder is `%LOCALAPPDATA%\IsochronousOniTests\live` (with `queue`, `state`, `game.pid`); the warden's log sits next to it.
- A mod's test project is `src/<Mod>.Tests/<Mod>.Tests.csproj`; its assembly is `<Mod>.Tests`.

### Code Naming
**Id:** blk-81d3dab6af5e  
**Tags:** harmony-patching, reflection, test-discovery, test-assertions, mod-entry-point

- Namespaces `Isochronous.TestRunner` (harness) and `Isochronous.TestKit` (kit).
- Types PascalCase, locals and parameters camelCase, private fields camelCase with no prefix. The harness's state lives in public static fields of static classes named for the concern (`Session`, `Harness`, `FixtureArea`, `Worldgen`, `Reflect`).
- The mod class is `TestRunnerMod : UserMod2`; the driver is `TestBehaviour`.
- Patch classes are `<Type>_<Method>_Patch`; trace patches end in `_Trace`.
- Reflection handles in `Reflect` are named `<Type><Member>` (`KInputManagerHasFocus`, `InterfaceToolIsAppFocused`, `PathNodeCell`); the self-check message uses the game's own `Type.member`.
- Waits are classes ending in `Wait` deriving from `Wait` (`FrameWait`, `GameSecondsWait`, `UntilWait`); the `TestContext` factory methods that make them are `Frames`, `WaitGameSeconds`, `WaitRealSeconds`, `WaitUntil`.
- Attributes end in `Attribute` and are used without the suffix: `[OniTest]`, `[Layer]`. `OniTest` options are PascalCase properties: `Timeout`, `FreshSave`, `KeepSave`, `Explicit`, `Boxed`, `NoColony`, `Worldgen`.
- Test classes are `public static` classes named for the area under test (`WireDrags`); test methods are `public static IEnumerator <Name>(TestContext t)` named for what is checked (`DragFromEnd`). The test id is `<Assembly>/<Class>.<Method>`. The attribute's display name starts with a short mod prefix (`"DAB: wire dragged from a bridge end to its neighbour connects both"`).
- Assertion methods are short (`True`, `False`, `Eq`, `Near`, `NotEq`, `Null`, `NotNull`, `Has`, `Lacks`, `Fail`) and take the message last.

### Command Line and Launcher
**Id:** blk-afb883826043  
**Tags:** command-line, live-session, game-launch

- Game arguments are `--onitest-<option>=value`, lower case, hyphen-separated: `--onitest-dir`, `--onitest-save`, `--onitest-filter`, `--onitest-timeout`, `--onitest-test-timeout`, `--onitest-keep`, `--onitest-trace`, `--onitest-server`.
- Launcher parameters are PowerShell PascalCase (`-Mods`, `-Filter`, `-Fixture`, `-With`, `-Steam`, `-TimeoutSec`, `-TestTimeoutSec`, `-KeepGame`, `-BuildOnly`, `-NoBuild`, `-NoCheck`, `-BuildArgs`, `-Label`, `-Trace`).
- `-Filter` is one word with no spaces (it travels through Steam's command line); globs use `*` and `?`, several separated by `;`.
- Run folder paths contain no spaces for the same reason.
- Live-session request files are `<run>.req` with `key=value` lines, renamed `.taken` when the game takes them; `quit.req` ends the session.

### Results
**Id:** blk-982a2140c0af  
**Tags:** run-result

`results.jsonl` fields are lower camel case: `id`, `assembly`, `class`, `method`, `name`, `layer`, `status`, `message`, `stack`, `durationSeconds`, `gameSeconds`, `logErrors`, `notes`. Statuses are lower case words: `pass`, `fail`, `error`, `timeout`, `skipped`. Screenshots are `artifacts/<Assembly>.<Class>.<Method>-<name>.png`.

### Related
**Id:** blk-86f3ccc4f182

- See also: [code style](code-style.md)

## StringsTemplate
**Id:** blk-fa5742b3b906  
**Applies to:** `tools/Translations/StringsTemplate/**`

### Files and Directories
**Id:** blk-51503f510e6b  
**Tags:** tool-build, translation-template, translations

- Folder, project file and assembly share one name: `StringsTemplate` (`StringsTemplate.csproj`, `StringsTemplate.dll`). The tool lives under `tools/Translations/`, next to `translations.py`.
- C# source is a single `Program.cs`.
- Outputs are named after the checked mod's assembly: `<translations dir>/<Mod>.pot` (the assembly name of the DLL passed in). Inputs are `<locale>.po` files in the same folder.

### Code Naming
**Id:** blk-7f6a26ed0265

#### Types
**Id:** blk-2114efedfc0a

- PascalCase. `Program` is `internal static`; the only other type is the nested `private sealed class Entry`. There is no namespace.

#### Methods
**Id:** blk-5e970e3a44e3

- PascalCase verbs naming the job: `Collect`, `WritePot`, `Escape`, `Unescape`, `CheckOptionKeys`, `CheckPo`, `ReadPo`, `Parameter`, `Quoted`, `SameParameters`, `LinkCount`, `LinksMatch`.
- Methods that check something are `Check*` and return the number of problems; predicates read as questions (`SameParameters`, `LinksMatch`).
- All methods are `private static`.

#### Variables
**Id:** blk-04b060e253dd

- camelCase for locals and parameters, named for what they hold: `managedDir`, `modDll`, `translationsDir`, `translated`, `entries`.
- Counters are short words in one declaration (`int missing = 0, stale = 0, empty = 0, refused = 0, obsolete = 0;`).
- The static regex field is PascalCase (`Parameters`) and `readonly`.
- Lambda parameters are one letter (`p`, `e`, `a`, `b`, `m`).

#### Fields
**Id:** blk-0e13b825438b

- `Entry` has public fields `Key` and `English`; there are no properties.

### Project-Specific Conventions
**Id:** blk-96cf073a4c6d

#### Translation keys
**Id:** blk-d15b30cc4eaf  
**Tags:** mod-strings, translation-template

- A key is the path through the mod's `ModStrings` tree with a `STRINGS.` prefix: `ModStrings.A.B.C` is `STRINGS.A.B.C`. The tool builds it from nested type names and the `LocString` field name, so the C# names are the keys.
- Keys are sorted with `string.CompareOrdinal` in the `.pot`.

#### Report text
**Id:** blk-491fc8e9674c  
**Tags:** console-output, translations

- Each line starts with an upper-case keyword (`FAIL`, `MISSING`, `STALE`, `REFUSED`, `EMPTY`, `OBSOLETE`) followed by the po file name and key.

#### Command line
**Id:** blk-4f71c0738539  
**Tags:** command-line

- Positional arguments only, in this order: game Managed directory, mod DLL, translations directory.

### Related
**Id:** blk-ea3099460d90

- See also: [code style](code-style.md), the StringsTemplate glossary

## WorkshopUpload
**Id:** blk-2969db66db9b  
**Applies to:** `tools/WorkshopUpload/**`

### Files and Directories
**Id:** blk-d3e770073713  
**Tags:** tool-build, steam-app-id

- Folder, project file and root namespace share one name: `WorkshopUpload` (`WorkshopUpload.csproj`, `namespace WorkshopUpload;`).
- One source file, `Program.cs`. Steam files keep Valve's names: `steam_appid.txt`, `steam_api64.dll`.

### Code Naming
**Id:** blk-aee6995bc1bd

#### Methods
**Id:** blk-38dfe1c2fab0  
**Tags:** command-line, exit-codes

- PascalCase. A command is a method named for it with an initial capital: `info` is `Info`, `description` is `Description`, `list` is `List`, `update` is `Update`, `publish` is `Publish`, `cloud` is `Cloud`, `download` is `Download`. Each takes the parsed arguments (`ulong id`, or `string[] args`) and returns the exit code.
- Helpers are verbs: `UploadToCloud`, `ParseTags`, `ParseVisibility`, `ParseOptions`, `Check`, `Await<T>`.
- All methods are `private static`; the class is `internal static class Program`.

#### Constants
**Id:** blk-4c50c395882e  
**Tags:** steam-app-id

- PascalCase `private const`: `AppId` (457140, the game) and `UploaderAppId` (636750, Klei's uploader tool).

#### Variables
**Id:** blk-85ee488abfcb  
**Tags:** steamworks-api, command-line

- camelCase: `cloudZip`, `cloudPreview`, `zipPath`, `previewPath`, `descFile`, `tagList`.
- Option values are looked up in a `Dictionary<string, string>` called `opts`.
- Steam handle and result types keep Steamworks naming, including its Hungarian-style fields (`details.m_rgchTitle`, `page.m_nResultsReturned`, `result.m_eResult`).
- Item ids are `ulong id` and wrapped as `new PublishedFileId_t(id)`.

### Project-Specific Conventions
**Id:** blk-885f77fd96da

#### Command line
**Id:** blk-d4922475357d  
**Tags:** command-line, item-visibility, workshop-tags

- A command is the first argument, lower-case: `info`, `description`, `list`, `update`, `publish`, `cloud`, `download`.
- Options are `--kebab-case` pairs of name and value: `--title`, `--description-file`, `--changenote`, `--visibility`, `--tags`. `ParseOptions` stores them under the name without the dashes, so an option the code reads is spelled exactly as it is typed.
- Visibility words: `public`, `friends`, `unlisted`, `private` (anything else is private).
- Tags are one comma-separated string using the Workshop's own tag names (`tweaks`, `Base Game`, `Spaced Out!`).

#### Steam Cloud names
**Id:** blk-dc54fea8c769  
**Tags:** steam-cloud

- The zip is always `mod_publish_data_file.zip` and a preview is `mod_publish_preview` plus the preview's lower-cased extension. These are the names Klei's own uploader uses; the extension lets Steam treat a GIF as animated.

#### Output
**Id:** blk-7d64c1088dd3  
**Tags:** console-output

- `label:  value` lines padded to align (`result:   `, `title:    `, `file:     `) in `Info`; `Description`, `Cloud` and `Download` use their own short labels.

### Related
**Id:** blk-94be299675d2

- See also: [code style](code-style.md), the WorkshopUpload glossary

## WorldgenDriver
**Id:** blk-3f89dac4cd94  
**Applies to:** `tools/WorldgenDriver/**`

### Files and Directories
**Id:** blk-28ae24c5737d  
**Tags:** run-result

- Folder, project, assembly and namespace are `WorldgenDriver`; the mod's `staticID` is `Isochronous.WorldgenDriver`.
- C# files by role: `Mod.cs` (the `UserMod2` entry point), `Patches.cs` (every Harmony patch), `Driver.cs` (state, command line, result writing).
- The launcher is `Invoke-Worldgen.ps1`, a PowerShell Verb-Noun name.
- Run output goes under `tools/WorldgenDriver/runs/` (git-ignored): `<Label>-<stamp>.jsonl` for results and `<Label>-<stamp>-session<N>.log` for each session's `Player.log`; `<stamp>` is `yyyyMMdd-HHmmss`.
- In the Klei folder (`Documents\Klei\OxygenNotIncluded`): `worldgen-driver\results.jsonl` and `worldgen-driver\list.txt`; backups are the original name plus `.worldgen-backup`.

### Code Naming
**Id:** blk-7321225beeb8

#### Classes
**Id:** blk-eec69329743c  
**Tags:** harmony-patching, mod-entry-point

- PascalCase. The mod class is `WorldgenDriverMod`; the state class is `Driver`.
- A Harmony patch class is `<GameType>_<Method>_Patch`: `MainMenu_OnSpawn_Patch`, `OfflineWorldGen_UpdateProgress_Patch`, `App_LateUpdate_Patch`, `OfflineWorldGen_OnError_Patch`, `OfflineWorldGen_DoExitFlow_Patch`, `App_LoadScene_Patch`, `Game_OnSpawn_Patch`. Each is `public static` with a `Prefix` or `Postfix` method.

#### Members
**Id:** blk-a4fb60b0a844  
**Tags:** logging

- `Driver` exposes PascalCase static properties and fields (`Active`, `Coordinate`, `TimeoutSeconds`, `WantExpansion1`, `Applied`); private state is camelCase (`expansionGiven`, `quitting`).
- Methods are verbs: `ReadCommandLine`, `BeginCoordinate`, `Finish`, `Progress`, `WriteResult`.
- Log prefix constant: `Driver.Tag`.

#### PowerShell
**Id:** blk-b2d0f975cc8f  
**Tags:** game-launch

- Parameters PascalCase (`-Coordinate`, `-ListFile`, `-Mods`, `-PerSession`, `-TimeoutSec`, `-Label`), switches for flags (`-Load`, `-NoGraphics`), `ValidateSet` for enumerations (`-Mode auto|base|spacedout`, `-Stories`, `-Mixing`).
- Functions Verb-Noun: `Set-Mode`, `Set-Mods`, `Read-Results`.
- Script variables camelCase (`$modsJson`, `$resultFile`, `$listPath`, `$sessionLog`).

### Project-Specific Conventions
**Id:** blk-12a3adabf260

#### Command-line options
**Id:** blk-aa65fc8f3058  
**Tags:** command-line

- `--worldgen` and `--worldgen-<name>` in kebab-case, each with `=value`: `--worldgen`, `--worldgen-list`, `--worldgen-out`, `--worldgen-timeout`, `--worldgen-expansion1`, `--worldgen-stories`, `--worldgen-mixing`, `--worldgen-load`. Booleans take `1` or `true`.

#### Result statuses
**Id:** blk-f9b58681c447  
**Tags:** run-result

- Lower-case, hyphenated words: `complete`, `loaded`, `failed`, `bad-args`, `wrong-mode`, `driver-error`, `crash`, `hang`, `stuck-before-start`. The launcher groups and filters by these strings, so a new status is added in `Driver.Finish` and in the launcher's summary together.

#### Result JSON
**Id:** blk-cecebc5b1133  
**Tags:** run-result

- One line per coordinate, field names camelCase: `status`, `coordinate`, `index`, `cluster`, `seed`, `applied`, `expansion1`, `stage`, `percent`, `secondsSinceProgress`, `secondsSinceStart`, `detail`, `build`, `time`, `errors`.
- The launcher adds `session` and `log` to its in-memory copies.

#### Coordinates
**Id:** blk-c03f0112aec4  
**Tags:** world-coordinate

- A coordinate is the game's settings coordinate, upper-case parts joined by `-`, such as `CERS-A-100-0-0-0` (base game) or `M-FLIP-C-100-0-0-0` (Spaced Out).

### Related
**Id:** blk-a26aafb78ff9

- See also: [code style](code-style.md), the WorldgenDriver glossary

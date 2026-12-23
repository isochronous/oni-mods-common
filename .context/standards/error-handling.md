---
tags: exception-handling
doc_id: doc-20872515d67a
description: "Error handling for each tool in tools/, one section per tool: exit codes, result and status lines, what is caught where, crash dialogs, loadout restores and logging"
---

# Error Handling Conventions

One section per tool; each section applies to its own tool's folder and holds that tool's rules.

## ModCheck
**Id:** blk-6670650613ce  
**Applies to:** `tools/ModCheck/**`

### Principles
**Id:** blk-4aa5247ed7a4  
**Tags:** exit-codes, runtime-mismatch, console-output

1. **Report every break, not the first.** A check run lists every type and method that fails, so one run shows the whole damage after a game update. `Main` counts failures and warnings and keeps going.
2. **Name the member.** Each line names the stage, the type and, for a JIT failure, the method, with the exception type and message.
3. **Tell a real break from a host artifact.** The check host is CoreCLR with no Unity engine; the game is Mono with one. Only the failures that the game would also hit count.
4. **The exit code is the verdict.** Callers (`common/tools/TestRunner/Invoke-OniTests.ps1`) read the exit code, not the text.

### Exit Codes
**Id:** blk-615b71d8cae1  
**Tags:** exit-codes

| Code | Meaning | Set in |
|------|---------|--------|
| 0 | every type loaded and every method compiled, warnings allowed | `Main`, `ALL CHECKS PASSED` |
| 1 | one or more failures | `Main`, `N FAILURE(S)` |
| 2 | wrong arguments, usage printed | `Main`, `args.Length < 2` |

The tool prints `usage: ModCheck <game Managed dir> <mod dll>` to standard output for exit code 2.

### Output Lines
**Id:** blk-635cd6eaebb7  
**Tags:** console-output

Everything goes to standard output, one line per event, with a fixed prefix:

| Prefix | Meaning |
|--------|---------|
| `OK <type>` | the type stage passed (interface maps resolved, static constructor ran) and the method loop finished; `FAIL jit` lines for its methods print before it |
| `FAIL type <type>: ...` | type load, interface map or static constructor failure |
| `FAIL jit <type>.<method>: ...` | a method body could not be compiled; `PrepareMethod` threw, for example `MissingMethodException` or `MissingFieldException` for a member the game no longer has |
| `FAIL loader: <type> :: <message>` | one loader exception from a `ReflectionTypeLoadException` |
| `FAIL: <exception>` | any other exception while loading the assembly |
| `WARN <stage> <member>: ...` | a runtime-mismatch artifact, counted separately and not a failure |

### Handling Patterns
**Id:** blk-b80f483cffaf

#### Per-type isolation
**Id:** blk-27d2629f8e78  
**Tags:** type-load-check, jit-check

The type stage and each method's JIT call are wrapped in their own `try`/`catch (Exception)` in `Main`. A failure goes to `Report`, the loop continues, and the type is not printed as `OK` when its type stage failed (`continue` after `Report`). The broad catch is the point of the tool: any exception from touching a type or method is a result to report.

#### Loader exceptions
**Id:** blk-82f4670e9d62  
**Tags:** console-output

`ReflectionTypeLoadException` from `asm.GetTypes()` is caught separately and every entry of `LoaderExceptions` becomes a `FAIL loader` line and a failure. Any other exception around the whole load becomes one `FAIL:` line with the full exception text.

#### Host artifacts
**Id:** blk-00ca86cc07f8  
**Tags:** runtime-mismatch, jit-check

`Report` treats an exception whose unwrapped message contains `ECall methods must be packaged into a system module` as a warning. That message means the host tried to run Unity native code, which works in the game. `MissingMethodException`, `MissingFieldException` and `TypeLoadException` are never downgraded. `BeginInvoke` and `EndInvoke` of delegates are not compiled at all, because their stubs throw `PlatformNotSupportedException` on CoreCLR and work on Mono. Abstract methods and methods with open generic parameters are skipped.

#### Unwrapping
**Id:** blk-76c47a4d4fde  
**Tags:** type-load-check

`Unwrap` follows `TypeInitializationException` to its inner exception, so a failing static constructor shows the cause and not the wrapper.

#### Assembly resolution
**Id:** blk-534f0b7eade5  
**Tags:** assembly-resolution

The `AssemblyResolve` handler looks for `<name>.dll` in the game's Managed folder and returns `null` when it is not there, which lets the runtime report the missing assembly in its own words.

### Anti-Patterns to Avoid
**Id:** blk-50d5a04f2f9a  
**Tags:** console-output, exit-codes, runtime-mismatch

- Stopping at the first failure; the count and the list are the output.
- Downgrading a failure to a warning without a runtime reason written next to the rule.
- Writing results to anything but standard output and the exit code; the callers capture both.

### Related
**Id:** blk-7f1a6895f34c

- See also: [code style](code-style.md)

## SaveRunner
**Id:** blk-dfeb1bab6188  
**Applies to:** `tools/SaveRunner/**`

### Principles
**Id:** blk-225bad67d9a6  
**Tags:** run-result, save-files, logging, mod-loadout

1. **A run always ends with a status.** Whatever goes wrong inside the game, `Runner.Finish` writes one JSON line to `<out>.status` and quits, so the launcher never waits on a game that has silently given up.
2. **Never write to the player's data.** The save is copied first and every `SaveLoader.Save` is blocked, so a failed run leaves the colony as it was.
3. **Leave a trace.** Anything that ends the process during a run logs its stack; every failure goes to `Player.log` under the `[SaveRunner] ` tag.
4. **Put the machine back.** The launcher restores `mods.json` in a `finally` block, whatever happened.

### Run Status
**Id:** blk-a1742b4823d2  
**Tags:** run-result, watchdog

`Runner.Finish(status, detail)` writes `{"status":..., "save":..., "detail":..., "realSeconds":...}` and calls `App.Quit()`. The first call wins (`Runner.Finished`).

| Status | Written by | Meaning |
|--------|-----------|---------|
| `done` | `RunBehaviour.Update` | the game seconds were reached; `detail` is the sample count |
| `timeout` | `App_LateUpdate_Patch` | no end after `--saverun-timeout` real seconds (default 900) |
| `no-save` | `App_LateUpdate_Patch` | the file named by `--saverun` does not exist |
| `runner-error` | `RunBehaviour.Update` | an exception in the per-frame driver; `detail` is the exception |

The launcher prints the status line, the number of probe rows and the run folder when the game has gone. A missing status file prints `(no status file: the run never finished)`.

### Handling Patterns
**Id:** blk-4db51d308caa

#### Driver
**Id:** blk-dbdec23d78e3  
**Tags:** run-result

`RunBehaviour.Update` runs its whole body in one `try`. The `catch` logs a warning, closes the CSV writer and finishes with `runner-error`. The broad catch is deliberate: an unattended run must end, with the reason recorded.

#### Fire-and-forget file writes
**Id:** blk-8cfa00557d4c  
**Tags:** run-result, logging

Writing the status file is wrapped in its own try/catch that logs a warning (`Runner.Finish`); a failed write must not stop the quit.

#### Optional hooks
**Id:** blk-c881d85c0855  
**Tags:** harmony-patching, logging

`SaveRunnerMod.TracePatch` returns with a warning when the target method is missing and catches an exception from `harmony.Patch`. A game update that moves `App.Restart` costs a warning, not the mod.

#### Crash dialog
**Id:** blk-07e31aa20eae  
**Tags:** crash-dialog

`OnLoad` sets `KCrashReporter.ignoreAll = true` and `terminateOnError = false` during a run. The game's crash dialog quits the process when the scene change destroys it, which ended runs without a word; exceptions still reach the log.

#### Command line
**Id:** blk-862fa77a8e5f  
**Tags:** command-line

`Runner.ReadCommandLine` ignores a number it cannot parse or that is not positive and keeps the default; `--saverun-speed` is clamped to 1 to 3. An unknown `--saverun-*` key is ignored.

#### The launcher
**Id:** blk-aa64035a160f  
**Tags:** game-launch, mod-loadout, watchdog, run-result

`Invoke-SaveRun.ps1` sets `$ErrorActionPreference = 'Stop'` and checks its preconditions with `throw` and a message that names the fix: save not found, game already running, Steam not found, `SaveRunner is not deployed; run: dotnet build tools/SaveRunner -c Release`, local mod folder not found, game not started within 120 s.

- A leftover `mods.json.saverun-backup` means an earlier launcher died: it is copied back over `mods.json` first, with a warning, so the real loadout is never overwritten by a modified one.
- The game process is stopped (`Stop-Process -Force`) 60 s after the status file stops changing and `TimeoutSec + 180` s after launch, and the launcher says which (`killed-after-status`, `killed`).
- The launcher sets no exit code of its own; a `throw` ends it with PowerShell's failure exit code, and a finished run returns 0 whatever the status, so read the printed status line or `probe.csv.status`.

### Logging
**Id:** blk-f7c3dad5aad4  
**Tags:** logging, probe

- All lines go through `Debug.Log` or `Debug.LogWarning` with the `Runner.Tag` prefix (`[SaveRunner] `).
- Warnings for problems the run survives; plain log lines for milestones (loading, colony loaded, running, finished, every quit call).
- Probe rows are copied to the log every tenth game second (`t % 10 == 0`) so the log shows the run progressing.

### Anti-Patterns to Avoid
**Id:** blk-1cec34c97303  
**Tags:** run-result, activation-guard, save-files, crash-dialog

- Calling `App.Quit()` directly instead of `Runner.Finish`: no status file is written.
- Loading the save from `MainMenu.OnSpawn`: the menu was torn down under a popup still laying out, which threw and opened the crash dialog. The load waits four seconds after the menu appears.
- Patching without the `Runner.Active` guard.
- Pointing the game at the original save; the launcher always copies it to the run folder.

### Related
**Id:** blk-bb6114284811

- See also: [code style](code-style.md)

## TestRunner
**Id:** blk-1b2fec46174b  
**Applies to:** `tools/TestRunner/**`

### Principles
**Id:** blk-23a64c67c430  
**Tags:** run-result, logging, mod-loadout, game-update-compatibility, save-files

1. **A session always ends with a status.** `Session.Finish` writes `results.jsonl.status` whatever happened, so the launcher never waits on a game that has silently given up.
2. **A test never takes the run down.** Each test's exception, timeout or logged error becomes that test's result and the next test runs.
3. **Never write to the player's data.** Saving is blocked outside the run folder, and the launcher backs up and restores `mods.json`.
4. **Leave a trace.** Whatever ends the process during a session logs its stack; everything goes to `Player.log` under the `[TestRunner] ` tag and into the run folder.
5. **A renamed game member names itself.** `Reflect.SelfCheck` fails the run with the member's name before the first test.

### Test Results
**Id:** blk-5d3610d2392d  
**Tags:** run-result, test-assertions, test-cleanup, watchdog

One JSON line per test in `results.jsonl`. The driver steps each test by hand (`RunOne` in `TestBehaviour.cs`) inside try/catch and `Classify` maps what it caught:

| Status | Cause |
|--------|-------|
| `pass` | the test ended with no exception and the game logged no error |
| `fail` | `OniAssertException` from `t.Assert`; a `Wait` that timed out (`timed out waiting for ...`); an `Error`, `Exception` or `Assert` the game logged during the test and `t.AllowLogError` did not allow |
| `error` | any other exception (`Type: message` and the stack) |
| `timeout` | the test's real-time deadline passed (`[OniTest(Timeout = n)]`, else `--onitest-test-timeout`) |
| `skipped` | `t.Skip(reason)`, or a `Worldgen` coordinate of the other mode |

Cleanups registered with `t.Cleanup` run after every test, in reverse order; one that throws is recorded in the result's notes and the others still run. `Harness.ResetTools` and `ParkMouse` run after every test.

### Session Status
**Id:** blk-a16ba6352e62  
**Tags:** run-result, watchdog, generated-worlds

`Session.Finish(status, detail)` writes one JSON line with the counts and quits (unless `--onitest-keep`, or a live session, which goes idle).

| Status | Written by | Meaning |
|--------|-----------|---------|
| `done` | `Session`, `TestBehaviour` | every selected test ran; `detail` is the summary |
| `runner-error` | `Session.Start`, `TestBehaviour` | test discovery failed, the HUD did not appear within 60 s, or the driver threw |
| `no-save` | `Session.Continue` | the fixture file does not exist |
| `timeout` | `App_LateUpdate_Patch` | no end after `--onitest-timeout` real seconds (default 600) |
| `worldgen-hang` | `Worldgen.Watch` | no worldgen progress for 300 s |

A failed world generation is not a session failure: its tests are written off as `fail` (`Session.WriteOff`) and the run goes on.

### Launcher Exit Codes
**Id:** blk-8aed4db67098  
**Tags:** run-result, game-launch, mod-build

`Invoke-OniTests.ps1` ends with:

| Code | Meaning |
|------|---------|
| 0 | session status `done` and every test passed |
| 1 | a test failed, errored or timed out, or no test ran |
| 2 | the session produced no status, or a status other than `done` (launch, load or crash: read `Player.log` in the run folder) |
| 3 | the build or the ModCheck pass failed |

Preconditions use `throw` with a message that names the fix: game already running, Steam not found, fixture not found, fixture of the wrong mode, test project not found, mod not deployed, Workshop mod not installed, local mod folder not found, game did not start within 120 s.

### Handling Patterns
**Id:** blk-0a556e7a86fb

#### Hand-stepped coroutines
**Id:** blk-ee72d04f56e6  
**Tags:** watchdog

`TestBehaviour.Guarded` and `RunOne` call `MoveNext` themselves inside try/catch. An exception inside a Unity-driven coroutine cannot be caught by its starter and a timeout cannot stop it. The real-time deadline is checked at every step.

#### Driver failures
**Id:** blk-1fbd16bb06a4  
**Tags:** run-result

An exception the driver did not expect ends the session at once as `runner-error` with the exception, never as an idle game waiting for the session timeout.

#### Side files
**Id:** blk-a0ed021080ba  
**Tags:** run-result, logging

Writing a result, the status file or the session state is wrapped in try/catch that logs a warning (`Session.Write`, `Session.Finish`, `Session.WriteState`); a failed write must not stop the run.

#### Crash dialog
**Id:** blk-ed7fda19418a  
**Tags:** crash-dialog, mod-entry-point

`OnLoad` sets `KCrashReporter.ignoreAll = true` and `terminateOnError = false`. The game's crash dialog quits the process when the scene change destroys it, which ended runs without a word; exceptions still reach the log.

#### Mods.json and the warden
**Id:** blk-73f72ee0a0b7  
**Tags:** mod-loadout, live-session, watchdog

The launcher copies `mods.json` to `mods.json.onitest-backup` before changing it. A leftover backup means an earlier launcher or warden died; the next run restores it first. `Watch-OniGame.ps1` puts the file back and removes the live-session folder once the game has exited; it ends a game that has been idle in its state file for over a minute, or busy three minutes past its own deadline.

#### One run at a time
**Id:** blk-040f34128326

The launcher takes the machine-wide mutex `Global\IsochronousOniTests` and says "waiting for it to finish" when another run holds it. An abandoned mutex is taken over.

### Logging
**Id:** blk-54e6d79709fb  
**Tags:** logging, test-assertions

- All harness lines use `Session.Tag` (`[TestRunner] `) through `Debug.Log` or `Debug.LogWarning`.
- `t.Log(text)` writes to the result's notes and to `Player.log` as `[TestRunner] <test id>: <text>`.
- Test code reports failures with `t.Assert.*` and its message argument, which names what was expected; `t.WaitUntil(cond, timeout, what)` fails with `what`.

### Anti-Patterns to Avoid
**Id:** blk-8ac04f4e983a  
**Tags:** run-result, reflection, test-pacing, test-assertions

- Calling `App.Quit()` directly instead of `Session.Finish`: no status is written.
- Reading a private game member by a bare `AccessTools` call in a test or kit file; it goes in `Reflect.cs` with a self-check.
- A test that builds, changes and clears frames apart; the game's sim callbacks arrive after the objects are gone. Wait game time between steps.
- An `Error` logged during a test that is expected (a game warning path): allow it with `t.AllowLogError(regex)`, do not loosen the check.
- Starting a run with the game open: the launcher refuses, except for its own live session.

### Related
**Id:** blk-4d93c98455cc

- See also: [code style](code-style.md)

## StringsTemplate
**Id:** blk-ac66443e4b29  
**Applies to:** `tools/Translations/StringsTemplate/**`

StringsTemplate is a console checker run by a script, so its error handling is its output and its exit code. A problem is a line on the console and a count that decides the exit code.

### Principles
**Id:** blk-be2fa051ef59  
**Tags:** refused-translation, mod-strings

1. **Report every problem, then fail.** `CheckPo` and `CheckOptionKeys` print each finding and keep going; `Main` fails after the last check, so one run shows the whole list.
2. **Name the key.** Every line carries the translation key (`STRINGS.A.B.C`) and the po file it concerns.
3. **Mirror the game where a check stands for it.** The parse `FAIL` says what the game's reader does ("the game's reader throws here and drops the whole file"), and `REFUSED` names the rule the game enforces on the English `{n}` parameters and `<link>` tags. `MISSING`, `STALE`, `EMPTY` and `OBSOLETE` are bookkeeping between the po and the DLL, not game refusals.
4. **Do not swallow.** The one `catch` in the tool turns a malformed po into a reported failure; nothing is caught and ignored.

### Exit codes
**Id:** blk-4943aa3d2f64  
**Tags:** exit-codes

| Code | Meaning | Where |
|------|---------|-------|
| 0 | `ALL CHECKS PASSED` | end of `Main` |
| 1 | `N PROBLEM(S)`, or `FAIL` for a DLL with no `ModStrings` class or no `LocString` fields | `Main` |
| 2 | fewer than three arguments; the usage line is printed | start of `Main` |

An exception that nothing catches (a missing DLL path, a game assembly that cannot load) ends the process with the .NET unhandled-exception output and a non-zero code. TODO(owner): decide whether bad paths should print a one-line `FAIL` and return 1, as the `ModStrings` check does.

### Report keywords
**Id:** blk-4e29c6e83e7b  
**Tags:** translations, refused-translation, console-output

All messages go to standard output through `Console.WriteLine`, each starting with an upper-case keyword:

| Keyword | Meaning | Counts toward exit code 1 |
|---------|---------|---------------------------|
| `FAIL` | structural failure: no `ModStrings`, no strings, an option key not in the tree, a po that does not parse | yes |
| `MISSING` | key is in the DLL, not in the po | yes |
| `STALE` | the po's `msgid` differs from the English now in the DLL (both texts are printed) | yes |
| `REFUSED` | the translation changes the set of `{...}` parameters, or has more `<link=` tags than the English or unmatched `</link>` | yes |
| `EMPTY` | the po has the key with an empty `msgstr` | no |
| `OBSOLETE` | the po has a key the DLL no longer has | no |

Each po ends with a one-line tally (`<file>: n/total translated, ...`).

### Handling Patterns
**Id:** blk-2ced13ba9b17

#### Reading a po file
**Id:** blk-f76eaa17fcbe  
**Tags:** refused-translation

`ReadPo` and `Quoted` throw `FormatException` for a quoted line the game's reader would choke on. `CheckPo` is the only catcher: it prints `FAIL <message>` and returns 1 for that file, and the other po files are still checked.

```csharp
catch (FormatException e)
{
	Console.WriteLine("FAIL " + e.Message);
	return 1;
}
```

The message names the file and line number.

#### Loading the mod
**Id:** blk-d1067c01b2e8  
**Tags:** assembly-resolution, mod-strings

`AssemblyResolve` looks in the game's Managed folder and returns null when the file is not there. Missing `ModStrings` or an empty tree is a `FAIL` with return 1 before any file is written.

#### Option keys
**Id:** blk-ccfb13edda27  
**Tags:** mod-options, mod-strings

`CheckOptionKeys` reads PLib `[Option]` and `[ConfigFile]` attributes by name (no PLib reference) and reports a `Title`, `Tooltip` or `Category` starting with `STRINGS.` that is not a key in the tree.

### Anti-Patterns to Avoid
**Id:** blk-8314ecaf5051  
**Tags:** refused-translation, translations, exit-codes, console-output

- Printing a problem without counting it, or counting without printing: `EMPTY` and `OBSOLETE` are printed and not counted on purpose; keep that split explicit.
- Passing a bad po silently. The game drops the whole file on a bad line, so the tool reports it.
- Relying on the exit code to say more than pass or fail: `translations.py` runs the tool with its output passed through to the console and counts any non-zero exit as one problem, so it does not tell 1 from 2. Keep the output readable for a person and the exit code non-zero for any problem.

### Related
**Id:** blk-e6e4e7300510

- See also: [code style](code-style.md), the StringsTemplate entities

## WorkshopUpload
**Id:** blk-01037bd175e1  
**Applies to:** `tools/WorkshopUpload/**`

WorkshopUpload is a console tool run by a person or by `tools/Release/release.py`. Its error handling is its exit code and what it prints. A failed Steam call must stop the run: a half-applied Workshop update is worse than none.

### Principles
**Id:** blk-57f9d76b2323  
**Tags:** steamworks-api, console-output, command-line, exit-codes

1. **Check every Steam result.** Each call-result is awaited and its `EResult` compared with `k_EResultOK`; anything else prints the result and returns 1.
2. **Return 2 for a usage error.** No arguments prints the usage and returns 2 before `SteamAPI.Init`. Any other usage error (an unknown command, `update` or `publish` with too few arguments, a missing `--title`) returns 2 inside the `try`, after Steam is initialised, so the `finally` shuts Steam down.
3. **Always shut Steam down.** `SteamAPI.Shutdown()` is in a `finally` around the dispatch.
4. **Say what the user needs to do.** Messages name what to check: Steam running and logged in, `steam_appid.txt` next to the exe, cloud quota, the Workshop legal agreement.

### Exit codes
**Id:** blk-f5665fc1a217  
**Tags:** console-output, item-download, legacy-workshop-item, exit-codes

| Code | Meaning | Where |
|------|---------|-------|
| 0 | the command succeeded | each command method |
| 1 | `SteamAPI.Init` failed; a Steam result was not OK (`Info`, `Description`, `List`, `Update`, `Publish`); or `Download` could not leave the item installed as a file (`DownloadItem` refused, not installed, install path is a directory or missing) | `Main`, `Info`, `Description`, `List`, `Update`, `Publish`, `Download` |
| 2 | usage error: no command, unknown command, `update` or `publish` with too few arguments, `--title` missing on publish | `Main`, `Update`, `Publish` |

`Info` prints `NOT a legacy single-file item` for an item with no file handle and still returns 0 when the Steam result is OK. Usage text, the `SteamAPI.Init` failure and the failure messages of `Description`, `List` and `Download`'s `DownloadItem` call go to standard error (`Console.Error`). The result line of `update` and `publish`, which carries a failed Steam result, and `Download`'s not-installed and bad-path lines go to standard output with the progress output.

### Handling Patterns
**Id:** blk-df99a0cd7953

#### Steam initialisation
**Id:** blk-d559ab194fa5  
**Tags:** steamworks-api, console-output, steam-app-id

```csharp
if (!SteamAPI.Init())
{
	Console.Error.WriteLine("SteamAPI.Init failed. Is the Steam client running and logged in? Is steam_appid.txt next to the exe?");
	return 1;
}
```

#### Steam call results
**Id:** blk-f4c749372262  
**Tags:** steamworks-api

`Await<T>` pumps `SteamAPI.RunCallbacks()` every 50 ms until the result arrives. It throws `TimeoutException` after 120 s and `Exception("Steam call I/O failure: ...")` when Steam reports an I/O failure.

#### Update calls
**Id:** blk-f9f9642e21b3  
**Tags:** steam-cloud, steamworks-api

`Check(bool ok, string what)` throws `Exception(what + " returned false")` when an `UpdatePublishedFile*` call refuses its input. `UploadToCloud` throws when `FileWrite` fails (cloud quota, or Steam Cloud disabled for the app). A failed `FileShare` only prints a warning, and the result of the later publish decides.

#### Warnings that do not stop the run
**Id:** blk-7b957b93956e  
**Tags:** workshop-tags, console-output

`publish` without `--tags` prints a warning, because untagged items do not show up in the Workshop's browse views.

#### Exceptions
**Id:** blk-07c96f923cc0  

There is no `catch` in the tool. A thrown exception ends the process with the .NET unhandled-exception output and a non-zero code, after `finally` has shut Steam down. `info`, `description` and `download` read `args[1]` without a length check, so a missing id ends that way rather than with a usage line. TODO(owner): add argument checks to those three commands so they return 2 with a usage line.

### Rules the code enforces
**Id:** blk-3df32ebac5d5  
**Tags:** legacy-workshop-item, item-download

- Publishing and updating use only the legacy `ISteamRemoteStorage` API. An item touched through `ISteamUGC` item update stops being downloadable by the game, permanently. `SteamUGC` appears only in `Download`, which reads and downloads and never writes.
- `Info` reports `NOT a legacy single-file item` for an item whose `m_hFile` is invalid: the game cannot download it. `Download` reports a directory install path as a failure ("Steam failed to download the mod").

### Anti-Patterns to Avoid
**Id:** blk-1fa28db3e3f8  
**Tags:** steamworks-api, legacy-workshop-item, console-output

- Ignoring an `EResult` and printing success.
- Adding a modern `ISteamUGC` update path for publish or update.
- Printing secrets: the tool prints the Steam persona name and id and item ids only; nothing else from the account.

### Related
**Id:** blk-3361ff0c531c

- See also: [code style](code-style.md), the WorkshopUpload entities

## WorldgenDriver
**Id:** blk-d00340fe992b  
**Applies to:** `tools/WorldgenDriver/**`

WorldgenDriver runs unattended: nobody watches the game, so every outcome has to become a result line or a log line. The mod turns each way a generation can end into a status; the launcher turns each way a session can end into a restart or a stop.

### Principles
**Id:** blk-6b5e188da28e  
**Tags:** run-result, mod-loadout, watchdog

1. **Every coordinate the driver attempts gets exactly one result line.** `Driver.Finish` writes it once; the `Finished` and `quitting` flags make a second call do nothing. A session that ends on `wrong-mode`, `driver-error`, `crash`, `hang` or `stuck-before-start` writes nothing for the coordinates after the current one, and a game the launcher kills (`killed`) or never sees start (`no-process`) leaves its coordinate in flight without a line. The launcher runs those again in the next session and gives up on the group after two sessions in a row with no result.
2. **Name the failure.** The status says which way it ended (`failed`, `hang`, `crash`), `stage` and `percent` say where, `detail` and `errors` say why.
3. **A session that cannot trust the game stops.** Hangs, crashes and driver errors quit the game; the launcher starts a new one.
4. **Never leave the player's setup changed.** The launcher backs up `mods.json` and `kplayerprefs.yaml` and restores them in `finally`.

### Result statuses
**Id:** blk-0c3aa2a70e1c  
**Tags:** run-result, watchdog, game-mode

`Driver.Finish(status, detail)` is the only writer. `canContinue` is true for the first four; any other status quits the game.

| Status | Meaning | Raised in |
|--------|---------|-----------|
| `complete` | generation finished; the game would load the colony | `App.LoadScene` prefix (scene `backend`) |
| `loaded` | with `--worldgen-load=1`, the colony loaded | `Game.OnSpawn` postfix |
| `failed` | the game's own failure path (`OfflineWorldGen.DoExitFlow`) ran | `DoExitFlow` prefix, after `Sim.Shutdown()` |
| `bad-args` | the coordinate cannot be parsed, or no cluster has its prefix in this mode | `MainMenu.OnSpawn` postfix |
| `wrong-mode` | the game is in base-game mode when Spaced Out was wanted, or the reverse | `MainMenu.OnSpawn` postfix |
| `driver-error` | an exception in the driver's own code; `detail` carries it | `MainMenu.OnSpawn` postfix `catch` |
| `crash` | `KCrashReporter.hasCrash` | `App.LateUpdate` watchdog |
| `hang` | no progress for `TimeoutSeconds` after the screen opened | `App.LateUpdate` watchdog |
| `stuck-before-start` | no progress for `TimeoutSeconds` before the screen opened (for example a mod restart dialog on the main menu) | `App.LateUpdate` watchdog |

### Handling Patterns
**Id:** blk-01c055e6d4f7

#### Patches
**Id:** blk-08d7268a068c  
**Tags:** harmony-patching, logging

`MainMenu_OnSpawn_Patch` wraps its work in `try`/`catch (Exception e)`: it logs `Debug.LogWarning(Driver.Tag + e)` and finishes with `driver-error`. Other patches are guarded by `Driver.Active` and do not throw. The two prefixes that replace game behaviour (`DoExitFlow`, `App.LoadScene`) return `false` only while the driver is active and unfinished.

#### Worldgen errors
**Id:** blk-066c3d0efe40  
**Tags:** generated-worlds, run-result, logging

`OfflineWorldGen.OnError` appends the error text (description plus exception) to `Driver.Errors` under a lock and logs a warning. The list is written into the result's `errors` array whatever the final status.

#### Result file
**Id:** blk-5f1243febda9  
**Tags:** run-result, logging

`WriteResult` creates the folder and appends one UTF-8 JSON line. A failure to write is caught, logged with `Debug.LogWarning` and does not stop the session.

#### Logging
**Id:** blk-3a01efe65d43  
**Tags:** logging, player-log

- Every message starts with `Driver.Tag`, `[WorldgenDriver] `, through `Debug.Log` or `Debug.LogWarning`.
- The launcher copies `Player.log` next to the results after each session, so a failed or hung coordinate can be traced.

#### Launcher
**Id:** blk-64bfa31b7823  
**Tags:** game-launch, watchdog, run-result, mod-loadout

- `$ErrorActionPreference = 'Stop'`; preconditions `throw` with a message that says what to do: no coordinates, the game already running, Steam not found, the driver not deployed (names the `dotnet build` command), a local mod folder that does not exist.
- A line that does not end in `}` (the game was still writing it) is skipped silently; a line that ends in `}` and fails `ConvertFrom-Json` is skipped with `Write-Warning`. Only complete, parsed lines count.
- A session with no result change for `TimeoutSec + 240` seconds has its game process killed and is reported `killed`; a game that never starts within 120 s is `no-process`.
- Two sessions in a row without a single result abandon the rest of that group with a warning naming the coordinates.
- A leftover `*.worldgen-backup` means an earlier run died before restoring: the script puts the backup back first rather than backing up the stripped file.
- Final output: results grouped by status and a table of every status other than `complete` and `loaded`.

### Anti-Patterns to Avoid
**Id:** blk-3ff6be6bc8ec  
**Tags:** run-result, mod-loadout, harmony-patching

- Writing a result line from more than one place for one coordinate. Go through `Finish`.
- Catching an exception in a patch and doing nothing: finish with `driver-error` so the launcher sees it.
- Leaving a backup in place: a restored `mods.json` is the player's loadout.

### Related
**Id:** blk-667e1681162b

- See also: [code style](code-style.md), the WorldgenDriver entities

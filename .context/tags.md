---
description: "The common store tag dictionary: each term a record here may carry, with the one sentence saying what a record must be about to earn it"
---
# Tags

## code-style
**Id:** blk-80e76b4e5970

A record earns this term when it is about the house style in which a tool's C# source code is written, including the parts of TestRunner, SaveRunner and WorldgenDriver that run inside the game as a mod.

## tool-build
**Id:** blk-1f629be4b4ef

A record earns this term when it is about building the tool with dotnet from its project file and the output that build produces.

## command-line
**Id:** blk-892fb4ac210f

A record earns this term when it is about the arguments and options the tool is started with and how it reads them.

## exit-codes
**Id:** blk-4176dd25e21e

A record earns this term when it is about the exit code the tool's process ends with and what each value means.

## console-output
**Id:** blk-59cca2d3f094

A record earns this term when it is about the lines the tool prints to the console and how they are worded.

## exception-handling
**Id:** blk-69216c3c6143

A record earns this term when it is about where a tool catches exceptions, in its own process or inside the game, and what it does once it has caught one.

## assembly-resolution
**Id:** blk-f474640b5235

A record earns this term when it is about how the tool finds the game assemblies that a loaded mod DLL references.

## game-update-compatibility
**Id:** blk-a366f4b1cbb5

A record earns this term when it is about keeping mods and their tests working after a game update changes the game's own code.

## type-load-check
**Id:** blk-d6c4e62220a2

A record earns this term when it is about the check that sets up each type's interface maps and static constructor to catch vtable setup failures.

## jit-check
**Id:** blk-8dbb1e3a1414

A record earns this term when it is about the check that compiles every method body with PrepareMethod to catch members the game no longer has.

## runtime-mismatch
**Id:** blk-3d6ea41132c8

A record earns this term when it is about the differences between the check's .NET 8 host and the game's Mono runtime that the check has to allow for.

## mod-build
**Id:** blk-1edf7943c6b1

A record earns this term when it is about compiling the mods with dotnet against the game's assemblies and deploying them into the game's mods folder.

## harmony-patching
**Id:** blk-675800fbb058

A record earns this term when it is about writing or applying the Harmony patches through which a mod changes game methods.

## mod-entry-point
**Id:** blk-34c8c58fdcd1

A record earns this term when it is about a mod's UserMod2 class and what it does when the game loads the mod.

## logging
**Id:** blk-0bb0f05abe08

A record earns this term when it is about what a mod writes to the game log and at which level.

## activation-guard
**Id:** blk-34fafb68ff7e

A record earns this term when it is about the tool's mod staying inert unless the game is started with its command-line argument.

## game-launch
**Id:** blk-cf98dabcac03

A record earns this term when it is about starting the game through Steam for a run and waiting for it to exit.

## run-result
**Id:** blk-436e614f5f15

A record earns this term when it is about the result file a run writes as it ends and how the launcher reads it.

## watchdog
**Id:** blk-8ac520521589

A record earns this term when it is about the real-time limits that end a stalled run or test.

## crash-dialog
**Id:** blk-ea9f259ad28d

A record earns this term when it is about the game's crash dialog and keeping it from ending an unattended run.

## mod-loadout
**Id:** blk-4be002002e64

A record earns this term when it is about which mods the game has enabled and putting the player's own mod list back afterwards.

## save-files
**Id:** blk-02de3e9b1131

A record earns this term when it is about Oxygen Not Included save files and what is loaded from or written to them.

## probe
**Id:** blk-5180095e5c1a

A record earns this term when it is about a probe that records readings once per game second during a run and the CSV columns it writes.

## reflection
**Id:** blk-56af6337b18f

A record earns this term when it is about reaching non-public members of the game or of another mod through reflection.

## game-mode
**Id:** blk-6a0a342a6aab

A record earns this term when it is about whether the game runs in base-game or Spaced Out mode and making a run match it.

## generated-worlds
**Id:** blk-6a2f0da09f23

A record earns this term when it is about running the game's world generation from a coordinate to produce a fresh world.

## test-pacing
**Id:** blk-de5b36445fcf

A record earns this term when it is about spacing a test's steps in game time so the game's simulation keeps up with them.

## test-cleanup
**Id:** blk-31b49f356103

A record earns this term when it is about how a test's area and changes are cleared or restored so tests do not affect each other.

## test-assertions
**Id:** blk-d7763d26f975

A record earns this term when it is about what a test checks and how it states the expected result.

## simulated-input
**Id:** blk-3012a8d7e8ab

A record earns this term when it is about driving the game's real tools and screens with mouse and key input fed by a test.

## live-session
**Id:** blk-ebe1240028af

A record earns this term when it is about a game that stays up after a run and takes the next run with the same loadout from its queue.

## test-discovery
**Id:** blk-490a25a12598

A record earns this term when it is about how the harness finds the [OniTest] methods in the test assemblies and selects which of them run.

## in-game-testing
**Id:** blk-65b021c9c675

A record earns this term when it is about testing a mod inside the running game with TestRunner and its [OniTest] coroutines.

## translations
**Id:** blk-740bca239794

A record earns this term when it is about translating a mod's player-visible strings and checking its translation files.

## mod-strings
**Id:** blk-823bc4ea09d0

A record earns this term when it is about the player-visible text a mod defines in ModStrings and the translations of that text.

## translation-template
**Id:** blk-ceff8e703f64

A record earns this term when it is about the .pot template the tool writes from the mod's strings.

## refused-translation
**Id:** blk-af36e36c6b25

A record earns this term when it is about the rules by which the game rejects a translation or a whole po file at load.

## mod-options
**Id:** blk-d4c6002472b5

A record earns this term when it is about the player-facing settings a mod exposes on its options screen and how the mod reads them.

## steam-workshop
**Id:** blk-5b26f11baba5

A record earns this term when it is about publishing a mod to its Steam Workshop item or updating that item.

## release-process
**Id:** blk-7e7cb4422cd0

A record earns this term when it is about cutting a release of a mod, from version bump and tag to the published download.

## legacy-workshop-item
**Id:** blk-c6c593d176e7

A record earns this term when it is about the legacy ISteamRemoteStorage single-file items that are the only Workshop items the game can download.

## steam-app-id
**Id:** blk-ee6166758751

A record earns this term when it is about the Steam app ids the tool runs under and the steam_appid.txt file that selects one.

## steam-cloud
**Id:** blk-8cae0326d6a9

A record earns this term when it is about staging files in the user's Steam Cloud before a publish or update refers to them.

## steamworks-api
**Id:** blk-ab925e27471c

A record earns this term when it is about calling Steam through Steamworks.NET and checking the result of each call.

## workshop-tags
**Id:** blk-05daba2100fc

A record earns this term when it is about the tags a Workshop item carries for the Workshop's browse views.

## item-visibility
**Id:** blk-1e8657396810

A record earns this term when it is about who can see a Workshop item and how its visibility is set.

## item-description
**Id:** blk-bc89f15a6634

A record earns this term when it is about the text shown on a Workshop item's page and in its change history.

## item-download
**Id:** blk-5c87dd4d9cd7

A record earns this term when it is about having Steam download a Workshop item and checking what it installed.

## player-log
**Id:** blk-50c64f233f7b

A record earns this term when it is about reading the game's Player.log to find out what went wrong in a run.

## world-coordinate
**Id:** blk-2fff9c3f5334

A record earns this term when it is about the game's settings coordinate for a cluster and the settings it carries.

## worldgen-progress
**Id:** blk-04645fc1bb82

A record earns this term when it is about the stage and percent the game reports while it generates a cluster.

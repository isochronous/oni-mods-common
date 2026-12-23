---
description: "What common (oni-mods-common) is and how every mod csproj imports it, then a map of its files: oni-mod.props, oni-mod.targets, ilrepack-plib.targets, src/Translations.cs, README.md and the ignore rules, then each shared tool and which tools call others"
---

# common

## What this is
**Id:** blk-c218b0b8e576

common is oni-mods-common (`https://github.com/isochronous/oni-mods-common`), the shared build configuration and tooling of the isochronous Oxygen Not Included mods, included in the ONI-Mods monorepo as the `common/` submodule. Every mod csproj imports `oni-mod.props` and `oni-mod.targets` through `$(OniCommon)`, which ONI-Mods sets in its `Directory.Build.props`, so the target framework, the game assembly references, game folder detection and the deploy-to-local-mods step change in one place after a game update. It also holds the translation loader compiled into mods that set `UseTranslations`, and the tools that make art and previews, check, test, release and publish the mods. The mod author uses it every time a mod in `mods/` is built, tested or released.

## Where things are
**Id:** blk-0aca56964b6a

Top-level folders and key files:

- `oni-mod.props`: imported at the top of a mod csproj. net48, C# 9, the game folder (`GameFolder`, `GameLibsFolder`, the `ONI_GAME_FOLDER` environment variable, then the known Steam folders) and `ModDeployFolder`.
- `oni-mod.targets`: imported at the bottom of a mod csproj. The game assembly references, the opt-in `ReferenceUnityUI`, `ReferenceImageConversion`, `UsePLib` and `UseTranslations` extras, the `EnsureGameLibs` check and the `DeployToLocalMods` step.
- `ilrepack-plib.targets`: the `MergePLib` target that merges PLib into the mod DLL when `UsePLib` is set, wired in by `oni-mod.targets` as `ILRepackTargetsFile`.
- `src/Translations.cs`: `Isochronous.Translations`, which registers a mod's `ModStrings` tree and applies its `translations/<locale>.po` files; compiled into mods that set `UseTranslations`.
- `tools/`: the shared tools (Kanim, MakePreview, ModCheck, ModTest, Release, SaveRunner, TestRunner, Translations, WorkshopUpload, WorldgenDriver) and `requirements.txt` for the Python ones. Each is described under Tools below.
- `README.md`: using common in a mod, the build knobs, what to do after a game update, translations, releases, Workshop publishing, previews, kanims, testing a mod in isolation and reproducing a report in a save.
- `.gitignore`: build and editor output (`bin/`, `obj/`, `.vs/`, `*.user`, `__pycache__/`), the `runs/` folders of WorldgenDriver, SaveRunner and TestRunner, and the Graystroke font.
- `.gitattributes`: LF line endings for the `.context/` files and for ICON's agent instructions, commands, skills, hooks and plugin files, union merges for the retrospective, ledger and friction logs, and binary image, document, archive and font types.

The `.context/` documents of this store, its only node: `standards/` (one section per tool), `domains/<Tool>/` for six of the tools, `domains/tooling-friction.md`, `tags.md`, `decisions/`, `retrospectives/`, and `projects.md`, which lists `tools` and the six tool folders.

## Tools
**Id:** blk-ce7fa1b580f1

`tools/` holds the command-line tools and development mods shared by every isochronous Oxygen Not Included mod: making kanims and Workshop previews, checking a mod DLL against the game, testing a mod alone or through its in-game tests, reproducing a report in a save or a worldgen, writing translation templates, and cutting releases to GitHub and the Steam Workshop. The mod author runs them from the ONI-Mods root or a mod's folder. Some call others: `tools/Release/release.py` uploads through `tools/WorkshopUpload/`, `tools/Release/release_mods.py` runs `tools/Release/release.py` for each mod it releases, `tools/TestRunner/Invoke-OniTests.ps1` runs `tools/ModCheck/`, `tools/Translations/translations.py` runs `tools/Translations/StringsTemplate/`, and `tools/ModTest/Test-OniMods.ps1` runs the `download` command of `tools/WorkshopUpload/` for a `-Steam` item the game has not registered yet.

- `tools/Kanim/kanim.py`: reads, writes, renders and extracts Klei kanims, from the command line or imported by a mod's art script.
- `tools/MakePreview/`: `tools/MakePreview/make_preview.py` composes the 256x256 sprite-and-caption Workshop preview; `tools/MakePreview/title_preview.py` makes the 512x512 preview with the mod's title over a background; `tools/MakePreview/fonts/` holds the fonts they use.
- `tools/ModCheck/`: a .NET 8 console tool that loads a mod DLL against the game assemblies and reports type-load and missing-member failures without launching the game. [Overview](domains/ModCheck/overview.md).
- `tools/ModTest/`: `tools/ModTest/Test-OniMods.ps1` launches the game with only the mods under development enabled and restores `mods.json` afterwards; `tools/ModTest/disabled.txt` and `tools/ModTest/included.txt` adjust the default loadout.
- `tools/Release/`: `tools/Release/release.py` builds, packages, tags and publishes one mod to GitHub and the Workshop; `tools/Release/release_mods.py` releases every mod that changed since its last release.
- `tools/SaveRunner/`: a dev mod plus `tools/SaveRunner/Invoke-SaveRun.ps1` that load a save unattended with saving blocked, record a probe once per game second and quit. [Overview](domains/SaveRunner/overview.md).
- `tools/TestRunner/`: a dev mod plus `tools/TestRunner/Invoke-OniTests.ps1` that run a mod's `[OniTest]` in-game tests unattended in the real game. [Overview](domains/TestRunner/overview.md).
- `tools/Translations/`: `tools/Translations/translations.py` rewrites each mod's `.pot` template from its built DLL and checks its `.po` files; `tools/Translations/StringsTemplate/` is the .NET 8 program it runs for that. [StringsTemplate overview](domains/StringsTemplate/overview.md).
- `tools/WorkshopUpload/`: the legacy-API Steam Workshop publisher, run as Klei's Oxygen Not Included Uploader (app 636750). [Overview](domains/WorkshopUpload/overview.md).
- `tools/WorldgenDriver/`: a dev mod plus `tools/WorldgenDriver/Invoke-Worldgen.ps1` that generate clusters in the real game unattended for a list of coordinates and write one result per coordinate. [Overview](domains/WorldgenDriver/overview.md).
- `tools/requirements.txt`: the Python packages the Python tools need (Pillow, numpy, scipy, UnityPy).

ModCheck, SaveRunner, TestRunner, StringsTemplate, WorkshopUpload and WorldgenDriver each have an overview, entities and glossary under `domains/<Tool>/` and a section in each standard. `tools/Kanim`, `tools/MakePreview`, `tools/ModTest`, `tools/Release` and `tools/Translations/translations.py` have no documents of their own.

<#
.SYNOPSIS
  Launch Oxygen Not Included with only the mods under development enabled, then restore the normal loadout.

.DESCRIPTION
  Backs up mods.json, rewrites it so only the given local mods are enabled (for both the base game
  and Spaced Out), launches the game (through Steam, or on oni-moono: -Runtime), waits for it to
  exit, and puts the backup back.
  Local mods that have no mods.json entry yet (freshly built ones) get one. Nothing else is touched:
  mod folders, configs and saves stay as they are.

.PARAMETER Mods
  Local mod folder names to enable. By default every folder under mods/local that holds a mod.yaml,
  except the names listed in disabled.txt next to this script (one per line, # for comments): mods
  that are not under development, such as third-party local mods or ones that will not be published.
.PARAMETER Omit
  Local mod folder names to leave disabled even though they are in the list, e.g. -Omit VentFreezeFix to
  check that a bug still happens without the fix.
.PARAMETER Only
  Enable just this one local mod and nothing else, e.g. -Only VentFreezeFix to test a mod in isolation.
  Replaces the list; cannot be combined with -Mods or -Omit.
.PARAMETER NoLocal
  Enable no local mods at all, only the -Steam items, e.g. -NoLocal -Steam 3816086407 to see how a
  Workshop mod behaves on its own. Cannot be combined with -Mods, -Omit or -Only.
.PARAMETER NoIncluded
  Leave out the Workshop items in included.txt, for a run that must see the game with nothing
  but the mods asked for, e.g. a data dump.
.PARAMETER Steam
  Workshop item ids to enable as well, e.g. -Steam 3816086407. The item must be subscribed. One the
  game has not registered yet (subscribed since its last launch) is downloaded through the Steam
  client with tools/WorkshopUpload, unpacked into mods/Steam/<id> and given a mods.json entry, the
  way the game itself installs it at launch. The ids in included.txt next to this script are
  always added (quality-of-life mods for testing).
.PARAMETER KeepDumps
  Keep the oni-data-dump.*.json files the data-dump mod writes during the session. By default they are
  deleted when the game exits, along with the mods.json backup once it has been restored.
.PARAMETER Runtime
  Stock (default: the game through Steam), Moono (oni-moono's player started directly with no
  arguments but its own --log (a file in %TEMP%, named when it launches), no --game: Moono takes the game folder from Steam; Steam's launch options are not used) or Both (a stock session, then, once that
  game is closed, a Moono session with the same loadout).
.PARAMETER MoonoExe
  oni-moono's player for -Runtime Moono or Both. Default: ONI_MOONO_EXE, else
  F:\modding\oni-moono\player\OniMoono.exe.
.PARAMETER DryRun
  Show the resulting loadout and the launch command of each session, and write the loadout to the
  scratch folder instead of touching the game.
#>
[CmdletBinding()]
param(
    [string[]]$Mods,
    [string[]]$Omit = @(),
    [string]$Only,
    [string[]]$Steam = @(),
    [switch]$NoLocal,
    [switch]$NoIncluded,
    [switch]$KeepDumps,
    [switch]$DryRun,
    [ValidateSet('Stock', 'Moono', 'Both')][string]$Runtime = 'Stock',
    [string]$MoonoExe = ''
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

# A top-level scalar from mod.yaml: double-quoted, single-quoted, or bare. Quoted values may hold the
# other quote character (Don't Count Eggs on Rails), so the quotes decide where the value ends.
function Get-YamlScalar([string]$text, [string]$key) {
    $m = [regex]::Match($text, '(?m)^' + $key + '\s*:\s*(?:"([^"]*)"|''([^'']*)''|([^\r\n#]+))')
    if (-not $m.Success) { return $null }
    foreach ($g in 1..3) { if ($m.Groups[$g].Success) { return $m.Groups[$g].Value.Trim() } }
    return $null
}

# Started with pwsh -File, a comma-separated argument arrives as one string: split the list parameters.
function Split-List([string[]]$values) { @($values | ForEach-Object { $_ -split ',' } | ForEach-Object { $_.Trim() } | Where-Object { $_ }) }
if ($PSBoundParameters.ContainsKey('Mods')) { $Mods = @(Split-List $Mods) }
$Omit = @(Split-List $Omit)
$Steam = @(Split-List $Steam)
# Workshop items always enabled for a session (quality-of-life mods: a wider zoom out, sandbox
# tools): included.txt next to this script, one item id per line, # for comments.
$includedFile = Join-Path $PSScriptRoot 'included.txt'
if (-not $NoIncluded -and (Test-Path -LiteralPath $includedFile)) {
    $included = @(Get-Content -LiteralPath $includedFile | ForEach-Object { ($_ -replace '#.*$', '').Trim() } | Where-Object { $_ })
    foreach ($id in $included) { if ($Steam -notcontains $id) { $Steam += $id } }
}

# --- self-contained helpers -------------------------------------------------------------------
$OniAppId    = 457140
$ProfileLink = Join-Path ([Environment]::GetFolderPath('MyDocuments')) 'Klei\OxygenNotIncluded'
# Get-GameProcess -Any: OxygenNotIncluded or any OniMoono but Moono's crash watcher. This script launches
# (through steam://, or Moono's player) with no arguments of its own, so the game it started is the one
# that starts after the launch: none may be open before it. GameProcess.ps1 also holds Get-GameFolder,
# Get-MoonoExe, Get-MoonoArgumentLine, Wait-MoonoGame and Stop-MoonoLaunch.
. (Join-Path $PSScriptRoot '..\TestRunner\GameProcess.ps1')

function Test-OniRunning {
    return [bool]((Get-GameProcess -Any) -or (Get-Process -Name 'Restarter' -ErrorAction SilentlyContinue))
}

function Assert-OniNotRunning {
    if (Test-OniRunning) { throw 'Oxygen Not Included (or its Restarter) is running. Close it first.' }
}

function Get-DotNetStringHash {
    # Mono/.NET Framework legacy string hash; the game stores it as a local mod's label.version (hash of the folder name).
    param([string]$s)
    [uint64]$mask = 4294967295
    [uint64]$h1 = 5381; [uint64]$h2 = 5381
    $cs = [int[]][char[]]$s + 0 + 0
    $i = 0
    while ($cs[$i] -ne 0) {
        $h1 = ((($h1 -shl 5) + $h1) -bxor [uint64]$cs[$i]) -band $mask
        if ($cs[$i + 1] -eq 0) { break }
        $h2 = ((($h2 -shl 5) + $h2) -bxor [uint64]$cs[$i + 1]) -band $mask
        $i += 2
    }
    [uint64]$r = ($h1 + (($h2 * 1566083941) -band $mask)) -band $mask
    return [BitConverter]::ToInt32([BitConverter]::GetBytes([uint32]$r), 0)
}
# -----------------------------------------------------------------------------------------------

$modsDir  = Join-Path $ProfileLink 'mods'
$modsJson = Join-Path $modsDir 'mods.json'
$localDir = Join-Path $modsDir 'local'
$dlcs     = @('EXPANSION1_ID', '')

# Default loadout: every local mod folder with a mod.yaml, minus disabled.txt.
$disabledFile = Join-Path $PSScriptRoot 'disabled.txt'
$disabled = @()
if (Test-Path -LiteralPath $disabledFile) {
    $disabled = @(Get-Content -LiteralPath $disabledFile | ForEach-Object { ($_ -replace '#.*$', '').Trim() } | Where-Object { $_ })
}
$skippedDisabled = @()
if (-not $PSBoundParameters.ContainsKey('Mods')) {
    $Mods = @()
    if (Test-Path -LiteralPath $localDir) {
        foreach ($dir in Get-ChildItem -LiteralPath $localDir -Directory | Sort-Object Name) {
            if (-not (Test-Path -LiteralPath (Join-Path $dir.FullName 'mod.yaml'))) { continue }
            if ($disabled -contains $dir.Name) { $skippedDisabled += $dir.Name; continue }
            $Mods += $dir.Name
        }
    }
}
$utf8     = New-Object System.Text.UTF8Encoding $false

if (-not $DryRun) { Assert-OniNotRunning }
if (-not (Test-Path -LiteralPath $modsJson)) { throw "No mods.json at $modsJson" }

if ($Only) {
    if ($PSBoundParameters.ContainsKey('Mods') -or $Omit.Count -gt 0) { throw "-Only cannot be combined with -Mods or -Omit" }
    $Mods = @($Only)
}
if ($NoLocal) {
    if ($PSBoundParameters.ContainsKey('Mods') -or $Omit.Count -gt 0 -or $Only) { throw "-NoLocal cannot be combined with -Mods, -Omit or -Only" }
    $Mods = @()
}

$data = [IO.File]::ReadAllText($modsJson, $utf8) | ConvertFrom-Json
$wanted = @{}
foreach ($m in $Mods) { if ($Omit -notcontains $m) { $wanted[$m] = $false } }
foreach ($m in $Omit) { if ($Mods -notcontains $m) { Write-Warning "-Omit '$m' is not in the mod list; nothing to omit" } }

# Disable everything, enable the wanted local mods and Workshop items.
$steamFound = @{}
foreach ($entry in $data.mods) {
    $id = $entry.label.id
    if ($entry.label.distribution_platform -eq 0 -and $wanted.ContainsKey($id)) {
        $entry.enabledForDlc = @($dlcs)
        $wanted[$id] = $true
    } elseif ($entry.label.distribution_platform -eq 1 -and $Steam -contains $id) {
        $entry.enabledForDlc = @($dlcs)
        $steamFound[$id] = $entry.label.title
    } else {
        $entry.enabledForDlc = @()
    }
}

# Add entries for wanted Workshop items the game has not registered yet: download through the Steam
# client (what the game does at launch), unpack the item's zip into mods/Steam/<id>, register it.
$steamDir = Join-Path $modsDir 'Steam'
$uploader = Join-Path $PSScriptRoot '..\WorkshopUpload\WorkshopUpload.csproj'
foreach ($id in $Steam) {
    if ($steamFound.ContainsKey($id)) { continue }
    Write-Host "Workshop item $id is not registered yet; checking it with the Steam client"
    # Steam reports subscription and install state per app, so the download runs as the game, not as the uploader app.
    $env:SteamAppId = '457140'; $env:SteamGameId = '457140'
    try { $out = & dotnet run -c Release --project $uploader -- download $id 2>&1 | ForEach-Object { "$_" } }
    finally { Remove-Item Env:SteamAppId, Env:SteamGameId -ErrorAction SilentlyContinue }
    $subscribed = ($out | Select-String -Pattern '^subscribed: True' -Quiet)
    $zip = ($out | Select-String -Pattern '^install path: (.+?) \(\d+ bytes\)$' | ForEach-Object { $_.Matches[0].Groups[1].Value } | Select-Object -First 1)
    $updated = ($out | Select-String -Pattern '^updated: (\d+)$' | ForEach-Object { [long]$_.Matches[0].Groups[1].Value } | Select-Object -First 1)
    if (-not $subscribed) { Write-Warning "Workshop item $id is not subscribed; the game would remove it again, so it is skipped"; continue }
    if (-not $zip -or -not (Test-Path -LiteralPath $zip)) { Write-Warning "Workshop item $id did not download:`n$($out -join "`n")"; continue }
    $target = Join-Path $steamDir $id
    $marker = Join-Path $target 'mod.yaml'
    if (-not (Test-Path -LiteralPath $marker) -or (Get-Item -LiteralPath $zip).LastWriteTimeUtc -gt (Get-Item -LiteralPath $marker).LastWriteTimeUtc) {
        if (Test-Path -LiteralPath $target) { Remove-Item -Recurse -Force $target }
        Expand-Archive -LiteralPath $zip -DestinationPath $target -Force
        Write-Host "Unpacked Workshop item $id into $target"
    }
    $title = $id; $staticID = $id
    $yaml = Join-Path $target 'mod.yaml'
    if (Test-Path -LiteralPath $yaml) {
        $text = Get-Content -LiteralPath $yaml -Raw
        $v = Get-YamlScalar $text 'title';    if ($null -ne $v) { $title = $v }
        $v = Get-YamlScalar $text 'staticID'; if ($null -ne $v) { $staticID = $v }
    }
    $data.mods += [pscustomobject]([ordered]@{
        label = [ordered]@{ distribution_platform = 1; id = $id; title = $title; version = $updated }
        status = 1; enabled = $false; enabledForDlc = @($dlcs); crash_count = 0; reinstall_path = $null; staticID = $staticID
    })
    $steamFound[$id] = $title
    Write-Host "Registered Workshop item '$title' ($id) for this run"
}

# Add entries for wanted local folders the game has not registered yet.
$list = New-Object System.Collections.ArrayList
foreach ($entry in $data.mods) { [void]$list.Add($entry) }
foreach ($id in @($wanted.Keys)) {
    if ($wanted[$id]) { continue }
    $folder = Join-Path $localDir $id
    if (-not (Test-Path -LiteralPath $folder)) {
        Write-Warning "No local mod folder '$id' under $localDir; skipped"
        continue
    }
    $title = $id; $staticID = $id
    $yaml = Join-Path $folder 'mod.yaml'
    if (Test-Path -LiteralPath $yaml) {
        $text = Get-Content -LiteralPath $yaml -Raw
        $v = Get-YamlScalar $text 'title';    if ($null -ne $v) { $title = $v }
        $v = Get-YamlScalar $text 'staticID'; if ($null -ne $v) { $staticID = $v }
    }
    [void]$list.Add([pscustomobject]([ordered]@{
        label = [ordered]@{ distribution_platform = 0; id = $id; title = $title; version = Get-DotNetStringHash $id }
        status = 1; enabled = $false; enabledForDlc = @($dlcs); crash_count = 0; reinstall_path = $null; staticID = $staticID
    }))
    $wanted[$id] = $true
    Write-Host "Registered new local mod '$id' ($title)"
}
$data.mods = $list.ToArray()
$data.mod_load_in_progress = $false
$json = $data | ConvertTo-Json -Depth 6

$enabled = @($data.mods | Where-Object { $_.enabledForDlc.Count -gt 0 } | ForEach-Object { $_.label.title })
Write-Host "Test loadout ($($enabled.Count) mods): $($enabled -join ', ')"
if ($Omit.Count -gt 0) { Write-Host "Omitted: $($Omit -join ', ')" }
if ($skippedDisabled.Count -gt 0 -and -not $Only -and -not $NoLocal) { Write-Host "Disabled by disabled.txt: $($skippedDisabled -join ', ')" }
if ($steamFound.Count -gt 0) { Write-Host "Workshop: $(($steamFound.GetEnumerator() | ForEach-Object { "$($_.Value) ($($_.Key))" }) -join ', ')" }

# The launch of each session: steam:// for the stock game; oni-moono's player started directly, with
# only its own --log argument (Moono takes the install from Steam), for Moono. Both: the stock session, then, once it is closed, Moono.
$legs = if ($Runtime -eq 'Both') { @('Stock', 'Moono') } else { @($Runtime) }
$launches = [ordered]@{}
foreach ($leg in $legs) {
    $launches[$leg] = if ($leg -eq 'Moono') {
        $moono = Get-MoonoExe $MoonoExe
        $moonoLog = Join-Path $env:TEMP "oni-modtest.moono-$(Get-Date -Format 'yyyyMMdd-HHmmss').log"
        $moonoArgs = Get-MoonoArgumentLine -LogPath $moonoLog
        [pscustomobject]@{ File = $moono; Arguments = $moonoArgs; Log = $moonoLog; Text = "$(ConvertTo-CommandLineArgument $moono) $moonoArgs" }
    } else {
        [pscustomobject]@{ File = "steam://rungameid/$OniAppId"; Arguments = ''; Text = "steam://rungameid/$OniAppId" }
    }
}

if ($DryRun) {
    $out = Join-Path $env:TEMP 'oni-modtest.mods.json'
    [IO.File]::WriteAllText($out, $json, $utf8)
    foreach ($leg in $legs) { Write-Host "Would launch ($leg): $($launches[$leg].Text)" }
    Write-Host "Dry run: loadout written to $out, game not launched."
    return
}


foreach ($leg in $legs) {
    if ($leg -ne $legs[0]) {
        # The game of the session before may take a moment to go, its crash watcher with it.
        Write-Host "Starting the $leg session."
        $deadline = (Get-Date).AddSeconds(30)
        while ((Test-OniRunning) -and (Get-Date) -lt $deadline) { Start-Sleep 1 }
        Assert-OniNotRunning
    }
    $backup = "$modsJson.modtest-$(Get-Date -Format 'yyyyMMdd-HHmmss')"
    Copy-Item -LiteralPath $modsJson -Destination $backup
    # The game marks mods.json "mod_load_in_progress" as it boots and clears it at the main menu; a game
    # closed before then leaves it set, and the next boot starts in mod safe mode with every mod off.
    # A launched game closed early is the usual cause here, so neither the test loadout nor the player's
    # loadout put back afterwards carries it.
    $backupText = [IO.File]::ReadAllText($backup, $utf8)
    [IO.File]::WriteAllText($backup, ($backupText -replace '("mod_load_in_progress"\s*:\s*)true', '${1}false'), $utf8)
    Write-Host "Backed up mods.json to $backup"
    $started = Get-Date
    # The game this run started, followed through the game's own restarts; the loadout goes back the
    # moment it exits, so a game the player launches afterwards gets the normal loadout. (Waiting for no
    # game at all held the test loadout in place for a game launched soon after, and that game ran with it.)
    $game = $null
    $launcher = $null
    $stockBefore = @()
    $strayHeld = $false
    try {
        [IO.File]::WriteAllText($modsJson, $json, $utf8)
        $launch = $launches[$leg]
        if ($leg -eq 'Moono') {
            Write-Host "Launching Oxygen Not Included on Moono: $($launch.Text)"
            $stockBefore = Get-StockGameIds
            $streams = Get-MoonoStreamPaths $launch.Log
            $launcher = Start-Process -FilePath $launch.File -ArgumentList $launch.Arguments -WorkingDirectory (Split-Path $launch.File -Parent) -PassThru -RedirectStandardOutput $streams.Out -RedirectStandardError $streams.Err
        } else {
            Write-Host 'Launching Oxygen Not Included through Steam...'
            Start-Process $launch.File
        }
        if ($leg -eq 'Moono') {
            # Fails at once if the stock game appears or OniMoono exits, instead of waiting 3 minutes.
            $game = Wait-MoonoGame $launcher $stockBefore 180 { Get-GameProcess -Any | Where-Object { $_.ProcessName -eq 'OniMoono' -and $_.StartTime -ge $started } } $launch.Log
        } else {
            $deadline = (Get-Date).AddSeconds(180)
            while (-not $game -and (Get-Date) -lt $deadline) {
                Start-Sleep 2
                $game = Get-GameProcess -Any | Where-Object { $_.StartTime -ge $started } | Select-Object -First 1
            }
            if (-not $game) { throw 'The game did not start within 3 minutes.' }
        }
        Write-Host "Game running ($($game.ProcessName)); waiting for it to exit..."
        while ($true) {
            # Read while it runs: the restarted game is any other game process started since this one
            # (none was open before the launch). Klei's Restarter starts it before this one exits, and
            # Moono's the moment it exits, so a time taken after the exit is seen would miss it.
            $oldId = $game.Id; $oldStart = $game.StartTime
            while (-not $game.HasExited) { Start-Sleep -Milliseconds 250 }
            $exited = Get-Date
            Write-Host "Game exited at $($exited.ToString('HH:mm:ss.fff'))."
            if ($leg -eq 'Moono') { $code = Get-MoonoExitCode $game $launcher $launch.Log; Write-Host "OniMoono exit code $(if ($null -eq $code) { 'unknown' } else { $code }); Moono's log: $($launch.Log)" }
            # A restart after a mod change goes through the game's Restarter, which the game starts
            # before it quits, so it is there by now: follow the game it starts.
            $restarter = Get-Process -Name 'Restarter' -ErrorAction SilentlyContinue | Select-Object -First 1
            if (-not $restarter) { Start-Sleep -Milliseconds 500; $restarter = Get-Process -Name 'Restarter' -ErrorAction SilentlyContinue | Select-Object -First 1 }
            if (-not $restarter) { break }
            Write-Host 'The game is restarting itself; following it...'
            $game = $null
            $deadline = (Get-Date).AddSeconds(60)
            while (-not $game -and (Get-Date) -lt $deadline) {
                Start-Sleep 1
                $game = Get-GameProcess -Any | Where-Object { $_.Id -ne $oldId -and $_.StartTime -ge $oldStart } | Select-Object -First 1
            }
            if (-not $game) { break }
        }
    }
    finally {
        # A Moono launch that failed before the game was found: end what it started (the launcher, a game
        # still booting) before the loadout goes back.
        if ($leg -eq 'Moono' -and -not $game) {
            # A stock game that is not provably this launch's stays up (it may be the player's) and holds
            # the loadout, so mods.json goes back only once it exits; ModTest has no warden, it waits here.
            $stray = @(Stop-MoonoLaunch $launcher $stockBefore $launch.Log)
            $strayWaitSec = 900
            $strayEnd = (Get-Date).AddSeconds($strayWaitSec)
            foreach ($id in $stray) {
                Write-Host "A stock OxygenNotIncluded (pid $id) started during the failed Moono launch; the runner cannot tell it from a game you opened, so it is left running. mods.json holds the test loadout until it exits (waiting up to $strayWaitSec s); your loadout goes back then. To restore now, close that game, or press Ctrl+C and run: Copy-Item '$backup' '$modsJson'"
                $left = [math]::Max(1, [int]($strayEnd - (Get-Date)).TotalSeconds)
                Wait-Process -Id $id -Timeout $left -ErrorAction SilentlyContinue
                if (Get-Process -Id $id -ErrorAction SilentlyContinue) { $strayHeld = $true }
            }
        }
        if ($strayHeld) {
            Write-Warning "A stock OxygenNotIncluded that started during the failed Moono launch is still running after $strayWaitSec s. mods.json still holds the TEST loadout; your own loadout is in the backup. Restore it once that game has closed:`n  Copy-Item '$backup' '$modsJson'"
        } elseif ($game -and -not $game.HasExited) {
            Write-Warning "The game is still running; mods.json NOT restored. Restore by hand when it closes:`n  Copy-Item '$backup' '$modsJson'"
        } else {
            Copy-Item -LiteralPath $backup -Destination $modsJson -Force
            # A copy keeps the backup's old date; dated now, the file shows when the loadout came back.
            (Get-Item -LiteralPath $modsJson).LastWriteTime = Get-Date
            Remove-Item -LiteralPath $backup -Force
            Write-Host "Restored the normal loadout at $((Get-Date).ToString('HH:mm:ss.fff')); backup removed."
            if (-not $KeepDumps) {
                # The data-dump mod rewrites its json files on every launch; the ones from this session are single-use.
                $dumps = @(Get-ChildItem -LiteralPath $ProfileLink -Filter 'oni-data-dump.*.json' -ErrorAction SilentlyContinue | Where-Object { $_.LastWriteTime -gt $started })
                foreach ($d in $dumps) { Remove-Item -LiteralPath $d.FullName -Force }
                if ($dumps.Count -gt 0) { Write-Host "Removed $($dumps.Count) data-dump json file(s) written this session." }
            }
        }
    }
}

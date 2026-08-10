# CAMPAIGN MANAGER
# Full rewrite - Foundation + Campaign + Characters + Server + Homebrew

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
[System.Windows.Forms.Application]::EnableVisualStyles()

# ============================================================
# CONSTANTS
# ============================================================

$Script:RootPath      = Split-Path -Parent $MyInvocation.MyCommand.Path
$Script:DataFolder    = Join-Path $RootPath "CampaignData"
$Script:BackupsFolder = Join-Path $DataFolder "Backups"
$Script:IndexPath     = Join-Path $DataFolder "index.html"
$Script:ServerPath    = Join-Path $DataFolder "server.js"
$Script:CharsPath     = Join-Path $DataFolder "Data\characters.json" # legacy single-file -- kept only as a read fallback
$Script:CharsFolder   = Join-Path $DataFolder "Data\characters"      # current per-character storage, mirrors server.js's CHARS_DIR
$Script:HomebrewPath  = Join-Path $DataFolder "homebrew"

# ------------------------------------------------------------
# Additional data file paths -- kept in sync with the file list
# server.js defines in SPLIT_DEFAULTS / SPLIT_ROUTES. Centralizing
# them here means any function that needs to inspect, back up, or
# report on a specific store can reference $Script:XPath instead of
# hardcoding "Data\whatever.json" in multiple places.
# ------------------------------------------------------------
$Script:LedgerDataPath      = Join-Path $DataFolder "Data\ledger-data.json"
$Script:QuestsPath          = Join-Path $DataFolder "Data\quests.json"
$Script:BestiaryPath        = Join-Path $DataFolder "Data\bestiary.json"
$Script:MapDataPath         = Join-Path $DataFolder "Data\map.json"
$Script:NpcsDataPath        = Join-Path $DataFolder "Data\npcs.json"
$Script:RollsPath           = Join-Path $DataFolder "Data\dice_rolls.json"
$Script:LoadingMsgPath      = Join-Path $DataFolder "Data\loading_messages.json"
$Script:KeepPath            = Join-Path $DataFolder "Data\keep.json"
$Script:WorldStatePath      = Join-Path $DataFolder "Data\world_state.json"
$Script:BountiesPath        = Join-Path $DataFolder "Data\bounties.json"
$Script:RumoursPath         = Join-Path $DataFolder "Data\rumours.json"
$Script:EncountersPath      = Join-Path $DataFolder "Data\encounters.json"
$Script:AchievementsPath    = Join-Path $DataFolder "Data\achievements.json"
$Script:ActivityFeedPath    = Join-Path $DataFolder "Data\activity_feed.json"
$Script:SessionTrackPath    = Join-Path $DataFolder "Data\session_tracking.json"
$Script:FactionRepPath      = Join-Path $DataFolder "Data\faction_reputation.json"
$Script:PlayerActivityPath  = Join-Path $DataFolder "Data\player_activity.json"
$Script:CampaignHistoryPath = Join-Path $DataFolder "Data\campaign_history.json"
$Script:HomebrewMagicPath   = Join-Path $DataFolder "Data\homebrew_magicitems.json"
$Script:WarTablePath        = Join-Path $DataFolder "Data\war_table.json"

# ------------------------------------------------------------
# Folders (as opposed to single JSON files) that hold per-campaign
# assets/data -- character portraits, faction/location/NPC records,
# icon images, etc. "New Campaign" empties these out in the cloned
# copy since their *contents*, not just a single JSON file, are
# campaign-specific.
# ------------------------------------------------------------
$Script:AvatarsFolder   = Join-Path $DataFolder "Avatars"
$Script:FactionsFolder  = Join-Path $DataFolder "Factions"
$Script:LocationsFolder = Join-Path $DataFolder "Locations"
$Script:NpcsFolder      = Join-Path $DataFolder "NPCs"
$Script:IconsFolder     = Join-Path $DataFolder "Data\Icons"
$Script:WarTableFolder  = Join-Path $DataFolder "WarTable"

# Image asset folders that mirror the ones server.js creates/serves
# (Images = backgrounds, LoadingScreens, Maps). These aren't in
# $Script:ClonedDataFolders below, so "New Campaign" leaves them alone --
# they're treated as reusable art assets rather than per-campaign data.
$Script:BackgroundsFolder    = Join-Path $DataFolder "Images"
$Script:LoadingScreensFolder = Join-Path $DataFolder "LoadingScreens"
$Script:MapsFolder           = Join-Path $DataFolder "Maps"

$Script:ClonedDataFolders = @(
    $Script:AvatarsFolder,
    $Script:FactionsFolder,
    $Script:LocationsFolder,
    $Script:NpcsFolder,
    $Script:IconsFolder,
    $Script:WarTableFolder
)

# Lookup table used by Get-DataFileSummary / Update-InfoBox so new files
# only need to be added in one place if the server's data model grows again.
$Script:KnownDataFiles = [ordered]@{
    "Ledger (inventory/vendors)" = $Script:LedgerDataPath
    "Characters"                 = $Script:CharsFolder
    "Quests"                     = $Script:QuestsPath
    "Bestiary"                   = $Script:BestiaryPath
    "Map"                        = $Script:MapDataPath
    "NPCs"                       = $Script:NpcsDataPath
    "Dice Rolls"                 = $Script:RollsPath
    "Loading Messages"           = $Script:LoadingMsgPath
    "Keep Management"            = $Script:KeepPath
    "World State"                = $Script:WorldStatePath
    "Bounty Board"               = $Script:BountiesPath
    "Rumours"                    = $Script:RumoursPath
    "Encounter Log"              = $Script:EncountersPath
    "Achievements"               = $Script:AchievementsPath
    "Activity Feed"              = $Script:ActivityFeedPath
    "Session Tracking"           = $Script:SessionTrackPath
    "Faction Reputation"         = $Script:FactionRepPath
    "Player Activity"            = $Script:PlayerActivityPath
    "Campaign History"           = $Script:CampaignHistoryPath
    "Homebrew Magic Items"       = $Script:HomebrewMagicPath
    "War Table"                  = $Script:WarTablePath
}

$Script:BgDark     = [System.Drawing.Color]::FromArgb(16, 17, 26)
$Script:BgMedium   = [System.Drawing.Color]::FromArgb(27, 28, 42)
$Script:BgPanel    = [System.Drawing.Color]::FromArgb(22, 23, 36)
$Script:GoldColor  = [System.Drawing.Color]::FromArgb(224, 184, 108)
$Script:AccentColor= [System.Drawing.Color]::FromArgb(108, 140, 255)
$Script:ParchColor = [System.Drawing.Color]::FromArgb(178, 182, 198)
$Script:TxtColor   = [System.Drawing.Color]::FromArgb(232, 233, 240)
$Script:RedColor   = [System.Drawing.Color]::FromArgb(224, 92, 92)
$Script:GreenColor = [System.Drawing.Color]::FromArgb(84, 196, 140)
$Script:BorderColor= [System.Drawing.Color]::FromArgb(52, 54, 74)

# Recursively applies a flat, hover-responsive style to every button/groupbox
# in a control tree. Called once after the window is built, so individual
# control-creation code above doesn't need to be touched.
function Set-ModernStyle {
    param($Control)
    foreach ($ctrl in @($Control.Controls)) {
        if ($ctrl -is [System.Windows.Forms.Button]) {
            $ctrl.FlatStyle = 'Flat'
            $ctrl.FlatAppearance.BorderSize = 0
            $ctrl.Cursor = [System.Windows.Forms.Cursors]::Hand
            $base = $ctrl.BackColor
            $lighten = {
                param($c, $amt)
                [System.Drawing.Color]::FromArgb(
                    [Math]::Min(255, $c.R + $amt),
                    [Math]::Min(255, $c.G + $amt),
                    [Math]::Min(255, $c.B + $amt)
                )
            }
            $darken = {
                param($c, $amt)
                [System.Drawing.Color]::FromArgb(
                    [Math]::Max(0, $c.R - $amt),
                    [Math]::Max(0, $c.G - $amt),
                    [Math]::Max(0, $c.B - $amt)
                )
            }
            $ctrl.FlatAppearance.MouseOverBackColor = (& $lighten $base 24)
            $ctrl.FlatAppearance.MouseDownBackColor = (& $darken $base 24)
        }
        elseif ($ctrl -is [System.Windows.Forms.GroupBox]) {
            $ctrl.Font = New-Object System.Drawing.Font("Segoe UI Semibold", 9.5)
            $ctrl.ForeColor = $Script:GoldColor
        }
        elseif ($ctrl -is [System.Windows.Forms.TextBox] -or $ctrl -is [System.Windows.Forms.ListBox] -or $ctrl -is [System.Windows.Forms.CheckedListBox]) {
            $ctrl.BorderStyle = 'FixedSingle'
        }
        if ($ctrl.Controls -and $ctrl.Controls.Count -gt 0) {
            Set-ModernStyle -Control $ctrl
        }
    }
}

$Script:ServerProcess = $null
$Script:TunnelProcess = $null
$Script:TunnelUrl = ""
$Script:MainForm = $null

# ------------------------------------------------------------
# Tunnel mode configuration. "Quick" spins up an ephemeral
# *.trycloudflare.com URL every time the server starts (the
# original behavior). "Dedicated" instead runs a named cloudflared
# tunnel (`cloudflared tunnel run <name>`) that the user has already
# created/configured/DNS-routed themselves -- so the quick tunnel is
# skipped entirely when a dedicated tunnel is in use. Persisted to
# disk so the choice survives across app restarts.
# ------------------------------------------------------------
$Script:TunnelSettingsPath   = Join-Path $Script:RootPath "tunnel-settings.json"
$Script:TunnelMode           = "Quick"
$Script:DedicatedTunnelName  = ""
$Script:DedicatedHostname    = ""

# ============================================================
# HELPERS
# ============================================================

function Write-Status {
    param([string]$Message, [string]$Type = "Info")
    $ts = Get-Date -Format "HH:mm:ss"
    $prefix = "[i]"
    if ($Type -eq "Error")   { $prefix = "[!]" }
    if ($Type -eq "Warning") { $prefix = "[?]" }
    if ($Type -eq "Success") { $prefix = "[+]" }
    $line = "$ts $prefix $Message"
    if ($Script:StatusBox) {
        $Script:StatusBox.AppendText("$line`r`n")
        $Script:StatusBox.ScrollToCaret()
    } else {
        Write-Host $line
    }
}

function Show-InfoDialog {
    param([string]$Message, [string]$Title = "Campaign Manager")
    [System.Windows.Forms.MessageBox]::Show($Message, $Title, 0, 64) | Out-Null
}

function Show-ErrorDialog {
    param([string]$Message, [string]$Title = "Error")
    [System.Windows.Forms.MessageBox]::Show($Message, $Title, 0, 16) | Out-Null
}

function Show-ConfirmDialog {
    param([string]$Message, [string]$Title = "Confirm")
    $r = [System.Windows.Forms.MessageBox]::Show($Message, $Title, 4, 32)
    return $r -eq [System.Windows.Forms.DialogResult]::Yes
}

function Show-InputDialog {
    param(
        [string]$Message,
        [string]$Title = "Campaign Manager",
        [string]$DefaultValue = ""
    )
    $d = New-Object System.Windows.Forms.Form
    $d.Text = $Title
    $d.Size = New-Object System.Drawing.Size(420, 160)
    $d.StartPosition = "CenterParent"
    $d.BackColor = $Script:BgDark
    $d.ForeColor = $Script:TxtColor
    $d.FormBorderStyle = "FixedDialog"
    $d.MaximizeBox = $false
    $d.MinimizeBox = $false

    $lbl = New-Object System.Windows.Forms.Label
    $lbl.Text = $Message
    $lbl.Location = New-Object System.Drawing.Point(15, 15)
    $lbl.Size = New-Object System.Drawing.Size(380, 40)
    $lbl.ForeColor = $Script:ParchColor
    $d.Controls.Add($lbl)

    $txt = New-Object System.Windows.Forms.TextBox
    $txt.Location = New-Object System.Drawing.Point(15, 60)
    $txt.Size = New-Object System.Drawing.Size(380, 25)
    $txt.Text = $DefaultValue
    $txt.BackColor = $Script:BgMedium
    $txt.ForeColor = $Script:TxtColor
    $d.Controls.Add($txt)

    $ok = New-Object System.Windows.Forms.Button
    $ok.Text = "OK"
    $ok.Location = New-Object System.Drawing.Point(220, 95)
    $ok.Size = New-Object System.Drawing.Size(80, 28)
    $ok.DialogResult = [System.Windows.Forms.DialogResult]::OK
    $ok.BackColor = $Script:AccentColor
    $ok.ForeColor = [System.Drawing.Color]::White
    $ok.FlatStyle = "Flat"
    $d.Controls.Add($ok)

    $cancelBtn = New-Object System.Windows.Forms.Button
    $cancelBtn.Text = "Cancel"
    $cancelBtn.Location = New-Object System.Drawing.Point(315, 95)
    $cancelBtn.Size = New-Object System.Drawing.Size(80, 28)
    $cancelBtn.DialogResult = [System.Windows.Forms.DialogResult]::Cancel
    $cancelBtn.BackColor = $Script:BgMedium
    $cancelBtn.ForeColor = $Script:GoldColor
    $cancelBtn.FlatStyle = "Flat"
    $d.Controls.Add($cancelBtn)

    $d.AcceptButton = $ok
    $d.CancelButton = $cancelBtn

    $result = $d.ShowDialog()
    if ($result -eq [System.Windows.Forms.DialogResult]::OK) {
        return $txt.Text
    }
    return $null
}

function Test-Empty {
    param([string]$Value)
    return ($null -eq $Value -or $Value.Length -eq 0 -or $Value.Trim().Length -eq 0)
}

# Recursively converts a PSCustomObject graph (as produced by ConvertFrom-Json
# on Windows PowerShell 5.1, which has no -AsHashtable parameter) into nested
# Hashtables/Arrays so the rest of the script can index with ["key"] syntax
# the same way it would under PowerShell 6+.
function ConvertTo-HashtableDeep {
    param($InputObject)

    if ($null -eq $InputObject) { return $null }

    if ($InputObject -is [System.Collections.IEnumerable] -and $InputObject -isnot [string] -and $InputObject -isnot [System.Collections.IDictionary]) {
        $list = @()
        foreach ($item in $InputObject) {
            $list += , (ConvertTo-HashtableDeep $item)
        }
        return , $list
    }

    if ($InputObject -is [System.Management.Automation.PSCustomObject]) {
        $hash = @{}
        foreach ($prop in $InputObject.PSObject.Properties) {
            $hash[$prop.Name] = ConvertTo-HashtableDeep $prop.Value
        }
        return $hash
    }

    return $InputObject
}

# ============================================================
# FOLDER SETUP
# ============================================================

function Initialize-Folders {
    if (-not (Test-Path $Script:DataFolder)) {
        New-Item -ItemType Directory -Path $Script:DataFolder -Force | Out-Null
    }
    if (-not (Test-Path $Script:BackupsFolder)) {
        New-Item -ItemType Directory -Path $Script:BackupsFolder -Force | Out-Null
    }
}

function Test-NeedsMigration {
    $rootIndex = Join-Path $Script:RootPath "index.html"
    return (Test-Path $rootIndex) -and -not (Test-Path $Script:IndexPath)
}

function Invoke-Migration {
    Write-Status "Starting migration to CampaignData folder..." "Info"
    if (-not (Test-Path $Script:DataFolder)) {
        New-Item -ItemType Directory -Path $Script:DataFolder -Force | Out-Null
    }
    $files = @("index.html", "server.js", "vendor_data.js", "talent_data.js", "SCFAV.svg", "srd_magicitems.json", "URLBackground.jpg")
    $folders = @("Data", "homebrew", "Images", "Avatars")
    foreach ($f in $files) {
        $src = Join-Path $Script:RootPath $f
        $dst = Join-Path $Script:DataFolder $f
        if ((Test-Path $src) -and -not (Test-Path $dst)) {
            Move-Item -Path $src -Destination $dst -Force
            Write-Status "Moved: $f" "Success"
        }
    }
    foreach ($fo in $folders) {
        $src = Join-Path $Script:RootPath $fo
        $dst = Join-Path $Script:DataFolder $fo
        if ((Test-Path $src) -and -not (Test-Path $dst)) {
            Move-Item -Path $src -Destination $dst -Force
            Write-Status "Moved folder: $fo" "Success"
        }
    }
    Write-Status "Migration complete" "Success"
}

function Check-Migration {
    if (Test-NeedsMigration) {
        $msg = "First-run detected. Move existing files to CampaignData subfolder?"
        if (Show-ConfirmDialog -Message $msg -Title "Migration Needed") {
            try {
                Invoke-Migration
                Show-InfoDialog -Message "Migration complete." -Title "Success"
            } catch {
                Show-ErrorDialog -Message ("Migration failed: " + $_.Exception.Message)
            }
        }
    }
}

# ============================================================
# BACKUPS
# ============================================================

function Get-BackupList {
    if (-not (Test-Path $Script:BackupsFolder)) { return @() }
    return Get-ChildItem -Path $Script:BackupsFolder -Directory | Sort-Object -Property Name -Descending
}

function New-Backup {
    param([string]$Reason = "Manual")
    $ts = Get-Date -Format "yyyy-MM-dd_HH-mm-ss"
    $name = $ts + "_" + $Reason
    $path = Join-Path $Script:BackupsFolder $name
    if (-not (Test-Path $Script:BackupsFolder)) {
        New-Item -ItemType Directory -Path $Script:BackupsFolder -Force | Out-Null
    }
    New-Item -ItemType Directory -Path $path -Force | Out-Null
    $dataFolder = Join-Path $Script:DataFolder "Data"
    if (Test-Path $dataFolder) {
        Copy-Item -Path $dataFolder -Destination $path -Recurse -Force
    }
    $hbFolder = Join-Path $Script:DataFolder "homebrew"
    if (Test-Path $hbFolder) {
        Copy-Item -Path $hbFolder -Destination $path -Recurse -Force
    }
    if (Test-Path $Script:IndexPath) {
        Copy-Item -Path $Script:IndexPath -Destination $path -Force
    }
    Write-Status "Backup: $name" "Success"
    return $name
}

function Restore-Backup {
    param([string]$BackupName)
    $path = Join-Path $Script:BackupsFolder $BackupName
    if (-not (Test-Path $path)) {
        Show-ErrorDialog -Message "Backup not found"
        return $false
    }
    New-Backup -Reason "PreRestore" | Out-Null
    $bkData = Join-Path $path "Data"
    $liveData = Join-Path $Script:DataFolder "Data"
    if (Test-Path $bkData) {
        if (Test-Path $liveData) { Remove-Item -Path $liveData -Recurse -Force }
        Copy-Item -Path $bkData -Destination $Script:DataFolder -Recurse -Force
    }
    $bkHb = Join-Path $path "homebrew"
    $liveHb = Join-Path $Script:DataFolder "homebrew"
    if (Test-Path $bkHb) {
        if (Test-Path $liveHb) { Remove-Item -Path $liveHb -Recurse -Force }
        Copy-Item -Path $bkHb -Destination $Script:DataFolder -Recurse -Force
    }
    $bkIndex = Join-Path $path "index.html"
    if (Test-Path $bkIndex) {
        Copy-Item -Path $bkIndex -Destination $Script:IndexPath -Force
    }
    Write-Status "Restored: $BackupName" "Success"
    return $true
}

function Remove-Backup {
    param([string]$BackupName)
    $path = Join-Path $Script:BackupsFolder $BackupName
    if (Test-Path $path) {
        Remove-Item -Path $path -Recurse -Force
        Write-Status "Deleted backup: $BackupName" "Success"
        return $true
    }
    return $false
}

# ============================================================
# NEW CAMPAIGN (clone this whole install into a fresh folder,
# then strip out the campaign-specific data/titles so it's a
# blank slate)
# ============================================================

# Translates a path that lives under $Script:RootPath into the equivalent
# path under $Destination, preserving the same relative folder structure.
function ConvertTo-DestinationPath {
    param([string]$OriginalPath, [string]$Destination)
    return $OriginalPath.Replace($Script:RootPath, $Destination)
}

# Deletes everything inside a folder but leaves the folder itself in
# place (so the app doesn't have to recreate it on next run).
function Clear-FolderContents {
    param([string]$Path)
    if (-not (Test-Path $Path)) { return }
    Get-ChildItem -Path $Path -Force | ForEach-Object {
        $itemPath = $_.FullName
        try { Remove-Item -Path $itemPath -Recurse -Force -ErrorAction Stop }
        catch { Write-Status ("Could not clear " + $itemPath + ": " + $_.Exception.Message) "Warning" }
    }
}

function Test-ValidCloneDestination {
    param([string]$Destination)
    if (Test-Empty $Destination) { return "Choose a destination folder." }
    $root = $Script:RootPath.TrimEnd('\')
    $dest = $Destination.TrimEnd('\')
    if ($dest -ieq $root) { return "Destination can't be the same folder this Campaign Manager is running from." }
    if ($dest.StartsWith($root + '\', [System.StringComparison]::OrdinalIgnoreCase)) {
        return "Destination can't be a subfolder of the current campaign folder."
    }
    if ($root.StartsWith($dest + '\', [System.StringComparison]::OrdinalIgnoreCase)) {
        return "Destination can't be a parent of the current campaign folder."
    }
    return $null
}

# Copies everything (script, CampaignData, Data, homebrew, images, etc.)
# from the folder this .ps1 lives in into $Destination via robocopy, then
# resets the campaign-identifying content in the copy only. The live/source
# campaign is never touched.
function Invoke-NewCampaignClone {
    param(
        [string]$Destination,
        [string]$Title,
        [string]$Subtitle,
        [string]$LoadingTitle,
        [string]$LoadingSubtitle,
        [bool]$ClearCharacters = $true,
        [bool]$ClearOtherData = $true
    )

    $err = Test-ValidCloneDestination -Destination $Destination
    if ($err) {
        Show-ErrorDialog -Message $err
        return $false
    }

    if (-not (Test-Path $Destination)) {
        New-Item -ItemType Directory -Path $Destination -Force | Out-Null
    }

    Write-Status "Cloning template to $Destination ..." "Info"
    $roboArgs = @(
        "`"$Script:RootPath`"",
        "`"$Destination`"",
        "/E", "/R:2", "/W:1", "/NFL", "/NDL", "/NJH", "/NJS",
        "/XD", "`"$(Join-Path $Script:RootPath 'node_modules')`"",
        "/XD", "`"$Script:BackupsFolder`""
    )
    try {
        $proc = Start-Process -FilePath "robocopy" -ArgumentList $roboArgs -Wait -PassThru -WindowStyle Hidden
        if ($proc.ExitCode -ge 8) {
            Write-Status ("Robocopy failed (exit code " + $proc.ExitCode + ")") "Error"
            Show-ErrorDialog -Message ("Robocopy failed with exit code " + $proc.ExitCode + ". Nothing in the new folder is guaranteed to be complete.")
            return $false
        }
        Write-Status ("Files copied (robocopy exit code " + $proc.ExitCode + ")") "Success"
    } catch {
        Write-Status ("Robocopy failed: " + $_.Exception.Message) "Error"
        Show-ErrorDialog -Message ("Copy failed: " + $_.Exception.Message)
        return $false
    }

    # Reset the header + loading-screen text in the copied index.html
    $newIndexPath = ConvertTo-DestinationPath -OriginalPath $Script:IndexPath -Destination $Destination
    if (Test-Path $newIndexPath) {
        Set-CampaignHeader -Title $Title -Subtitle $Subtitle -LoadingTitle $LoadingTitle -LoadingSubtitle $LoadingSubtitle -IndexPath $newIndexPath | Out-Null
        Write-Status "Header/loading text reset in new campaign" "Success"
    } else {
        Write-Status "Could not find index.html in the new campaign folder to reset titles" "Warning"
    }

    # Reset characters -- clear the per-character folder (and remove any
    # leftover legacy single-file copy so it can't get picked up as a
    # fallback and repopulate the roster on next read).
    if ($ClearCharacters) {
        $newCharsFolder = ConvertTo-DestinationPath -OriginalPath $Script:CharsFolder -Destination $Destination
        if (-not (Test-Path $newCharsFolder)) { New-Item -ItemType Directory -Path $newCharsFolder -Force | Out-Null }
        Clear-FolderContents -Path $newCharsFolder
        $newCharsPath = ConvertTo-DestinationPath -OriginalPath $Script:CharsPath -Destination $Destination
        if (Test-Path $newCharsPath) { Remove-Item -Path $newCharsPath -Force -ErrorAction SilentlyContinue }
        Write-Status "Characters cleared in new campaign" "Success"
    }

    # Reset every other known data store (quests, npcs, bestiary, world state, etc.)
    if ($ClearOtherData) {
        foreach ($label in $Script:KnownDataFiles.Keys) {
            if ($label -eq "Characters") { continue }
            $origPath = $Script:KnownDataFiles[$label]
            $newPath = ConvertTo-DestinationPath -OriginalPath $origPath -Destination $Destination
            if (Test-Path $newPath) {
                $blank = "{}"
                if ($label -match "Rolls|Feed|Log|History|Rumours|Bounty") { $blank = "[]" }
                try { Set-Content -Path $newPath -Value $blank -Encoding UTF8 } catch {}
            }
        }
        Write-Status "Other campaign data files reset in new campaign" "Success"

        foreach ($folder in $Script:ClonedDataFolders) {
            $newFolder = ConvertTo-DestinationPath -OriginalPath $folder -Destination $Destination
            Clear-FolderContents -Path $newFolder
        }
        Write-Status "Cleared Avatars/Factions/Locations/NPCs/Icons/WarTable in new campaign" "Success"
    }

    Write-Status ("New campaign created at " + $Destination) "Success"
    return $true
}

function Show-NewCampaignDialog {
    $d = New-Object System.Windows.Forms.Form
    $d.Text = "New Campaign"
    $d.Size = New-Object System.Drawing.Size(520, 460)
    $d.StartPosition = "CenterParent"
    $d.BackColor = $Script:BgDark
    $d.ForeColor = $Script:TxtColor
    $d.FormBorderStyle = "FixedDialog"
    $d.MaximizeBox = $false
    $d.MinimizeBox = $false

    $lblInfo = New-Object System.Windows.Forms.Label
    $lblInfo.Text = "Copies everything in this Campaign Manager's folder into a new`r`nlocation, then clears out the campaign-specific data below.`r`nThe campaign you're currently running is not touched."
    $lblInfo.Location = New-Object System.Drawing.Point(20, 15)
    $lblInfo.Size = New-Object System.Drawing.Size(470, 55)
    $lblInfo.ForeColor = $Script:ParchColor
    $d.Controls.Add($lblInfo)

    $lblDest = New-Object System.Windows.Forms.Label
    $lblDest.Text = "Destination:"
    $lblDest.Location = New-Object System.Drawing.Point(20, 80)
    $lblDest.Size = New-Object System.Drawing.Size(100, 20)
    $lblDest.ForeColor = $Script:GoldColor
    $d.Controls.Add($lblDest)

    $txtDest = New-Object System.Windows.Forms.TextBox
    $txtDest.Location = New-Object System.Drawing.Point(20, 102)
    $txtDest.Size = New-Object System.Drawing.Size(370, 25)
    $txtDest.ReadOnly = $true
    $txtDest.BackColor = [System.Drawing.Color]::FromArgb(20, 20, 40)
    $txtDest.ForeColor = $Script:TxtColor
    $d.Controls.Add($txtDest)

    $btnBrowse = New-Object System.Windows.Forms.Button
    $btnBrowse.Text = "Browse..."
    $btnBrowse.Location = New-Object System.Drawing.Point(400, 100)
    $btnBrowse.Size = New-Object System.Drawing.Size(90, 28)
    $btnBrowse.BackColor = $Script:BgMedium
    $btnBrowse.ForeColor = $Script:GoldColor
    $btnBrowse.FlatStyle = "Flat"
    $btnBrowse.Add_Click({
        $fbd = New-Object System.Windows.Forms.FolderBrowserDialog
        $fbd.Description = "Choose a folder for the new campaign"
        if ($fbd.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) {
            $txtDest.Text = $fbd.SelectedPath
        }
    })
    $d.Controls.Add($btnBrowse)

    $y = 145
    $mkField = {
        param($labelText, $defaultText, $yy)
        $l = New-Object System.Windows.Forms.Label
        $l.Text = $labelText
        $l.Location = New-Object System.Drawing.Point(20, $yy)
        $l.Size = New-Object System.Drawing.Size(140, 20)
        $l.ForeColor = $Script:ParchColor
        $d.Controls.Add($l)
        $c = New-Object System.Windows.Forms.TextBox
        $c.Location = New-Object System.Drawing.Point(160, ($yy - 3))
        $c.Size = New-Object System.Drawing.Size(330, 25)
        $c.Text = $defaultText
        $c.BackColor = [System.Drawing.Color]::FromArgb(20, 20, 40)
        $c.ForeColor = $Script:TxtColor
        $d.Controls.Add($c)
        return $c
    }

    $txtTitle = & $mkField "Campaign Title:" "New Campaign" $y
    $y += 35
    $txtSubtitle = & $mkField "Subtitle:" "" $y
    $y += 35
    $txtLoadTitle = & $mkField "Loading Title:" "New Campaign" $y
    $y += 35
    $txtLoadSub = & $mkField "Loading Subtitle:" "Preparing your adventure..." $y
    $y += 45

    $chkChars = New-Object System.Windows.Forms.CheckBox
    $chkChars.Text = "Clear all characters"
    $chkChars.Checked = $true
    $chkChars.Location = New-Object System.Drawing.Point(20, $y)
    $chkChars.Size = New-Object System.Drawing.Size(460, 25)
    $chkChars.ForeColor = $Script:ParchColor
    $d.Controls.Add($chkChars)
    $y += 30

    $chkData = New-Object System.Windows.Forms.CheckBox
    $chkData.Text = "Clear other campaign data/folders (quests, NPCs, Avatars, Factions, Locations, Icons, etc.)"
    $chkData.Checked = $true
    $chkData.Location = New-Object System.Drawing.Point(20, $y)
    $chkData.Size = New-Object System.Drawing.Size(460, 25)
    $chkData.ForeColor = $Script:ParchColor
    $d.Controls.Add($chkData)
    $y += 40

    $bCreate = New-Object System.Windows.Forms.Button
    $bCreate.Text = "Create New Campaign"
    $bCreate.Location = New-Object System.Drawing.Point(160, $y)
    $bCreate.Size = New-Object System.Drawing.Size(200, 40)
    $bCreate.BackColor = $Script:GreenColor
    $bCreate.ForeColor = [System.Drawing.Color]::White
    $bCreate.FlatStyle = "Flat"
    $bCreate.Add_Click({
        $dest = $txtDest.Text.Trim()
        $err = Test-ValidCloneDestination -Destination $dest
        if ($err) {
            Show-ErrorDialog -Message $err
            return
        }
        $msg = "Copy this Campaign Manager into:`r`n$dest`r`n`r`nand reset its campaign data? This can take a moment for large folders."
        if (-not (Show-ConfirmDialog -Message $msg -Title "Confirm New Campaign")) {
            return
        }
        $ok = Invoke-NewCampaignClone -Destination $dest -Title $txtTitle.Text.Trim() -Subtitle $txtSubtitle.Text.Trim() -LoadingTitle $txtLoadTitle.Text.Trim() -LoadingSubtitle $txtLoadSub.Text.Trim() -ClearCharacters ([bool]$chkChars.Checked) -ClearOtherData ([bool]$chkData.Checked)
        if ($ok) {
            Show-InfoDialog -Message ("New campaign created at:`r`n" + $dest)
            $d.Close()
        }
    })
    $d.Controls.Add($bCreate)

    $bCancel = New-Object System.Windows.Forms.Button
    $bCancel.Text = "Cancel"
    $bCancel.Location = New-Object System.Drawing.Point(370, $y)
    $bCancel.Size = New-Object System.Drawing.Size(120, 40)
    $bCancel.BackColor = $Script:BgMedium
    $bCancel.ForeColor = $Script:GoldColor
    $bCancel.FlatStyle = "Flat"
    $bCancel.Add_Click({ $d.Close() })
    $d.Controls.Add($bCancel)

    $d.Size = New-Object System.Drawing.Size(520, ($y + 100))
    $d.ShowDialog() | Out-Null
}

# ============================================================
# CAMPAIGN HEADER (index.html)
# ============================================================

function Get-CampaignHeader {
    if (-not (Test-Path $Script:IndexPath)) {
        return @{ Title = ""; Subtitle = ""; LoadingTitle = ""; LoadingSubtitle = "" }
    }
    $content = Get-Content -Path $Script:IndexPath -Raw -Encoding UTF8
    $title = ""
    $subtitle = ""
    $loadingTitle = ""
    $loadingSubtitle = ""
    if ($content -match '<title>([^<]*)</title>') {
        $title = $matches[1]
    }
    if ($content -match '<div class="hdr">[\s\S]*?<h1>([^<]*)</h1>') {
        $title = $matches[1]
    }
    if ($content -match '<div class="hdr">[\s\S]*?<h1>[^<]*</h1>\s*<p>([^<]*)</p>') {
        $subtitle = $matches[1]
    }
    if ($content -match '<div class="loading-title">([^<]*)</div>') {
        $loadingTitle = $matches[1]
    }
    if ($content -match '<div class="loading-subtitle">([^<]*)</div>') {
        $loadingSubtitle = $matches[1]
    }
    return @{ Title = $title; Subtitle = $subtitle; LoadingTitle = $loadingTitle; LoadingSubtitle = $loadingSubtitle }
}

function Set-CampaignHeader {
    param(
        [string]$Title,
        [string]$Subtitle,
        [string]$LoadingTitle = $null,
        [string]$LoadingSubtitle = $null,
        [string]$IndexPath = $null
    )
    $targetIndex = if ($IndexPath) { $IndexPath } else { $Script:IndexPath }
    if (-not (Test-Path $targetIndex)) {
        Show-ErrorDialog -Message "index.html not found"
        return $false
    }
    $content = Get-Content -Path $targetIndex -Raw -Encoding UTF8
    $titleE = $Title -replace '<', '&lt;' -replace '>', '&gt;'
    $subE = $Subtitle -replace '<', '&lt;' -replace '>', '&gt;'
    $content = $content -replace '<title>[^<]*</title>', ('<title>' + $titleE + '</title>')
    $p1 = '(<div class="hdr">[\s\S]*?<h1>)[^<]*(</h1>)'
    $r1 = '${1}' + $titleE + '${2}'
    $content = $content -replace $p1, $r1
    $p2 = '(<div class="hdr">[\s\S]*?<h1>[^<]*</h1>\s*<p>)[^<]*(</p>)'
    $r2 = '${1}' + $subE + '${2}'
    $content = $content -replace $p2, $r2
    if ($null -ne $LoadingTitle) {
        $ltE = $LoadingTitle -replace '<', '&lt;' -replace '>', '&gt;'
        $p3 = '(<div class="loading-title">)[^<]*(</div>)'
        $r3 = '${1}' + $ltE + '${2}'
        $content = $content -replace $p3, $r3
    }
    if ($null -ne $LoadingSubtitle) {
        $lsE = $LoadingSubtitle -replace '<', '&lt;' -replace '>', '&gt;'
        $p4 = '(<div class="loading-subtitle">)[^<]*(</div>)'
        $r4 = '${1}' + $lsE + '${2}'
        $content = $content -replace $p4, $r4
    }
    Set-Content -Path $targetIndex -Value $content -Encoding UTF8 -NoNewline
    Write-Status "Header updated: $Title" "Success"
    return $true
}

# ============================================================
# CHARACTERS
# ============================================================

# Mirrors JavaScript's encodeURIComponent for building character filenames.
# Doesn't need to be byte-for-byte identical to JS's own escape set --
# it only needs to be a valid, reversible percent-encoding, since both
# sides decode with %XX-aware unescaping (decodeURIComponent in
# server.js, UnescapeDataString here) regardless of which characters
# the *encoder* chose to escape.
function ConvertTo-HbUrlEncoded {
    param([string]$Value)
    return [System.Uri]::EscapeDataString($Value)
}

# Reads every Data/characters/*.json file and merges them into the same
# {name: record} shape the rest of the tool (and server.js's GET
# /characters) already expects, so nothing downstream had to change.
function Get-Characters {
    $result = @{}
    if (Test-Path $Script:CharsFolder) {
        $files = Get-ChildItem -Path $Script:CharsFolder -Filter "*.json" -File -ErrorAction SilentlyContinue
        foreach ($f in $files) {
            try {
                $content = Get-Content -Path $f.FullName -Raw
                if (Test-Empty $content) { continue }
                $obj = $content | ConvertFrom-Json -ErrorAction Stop
                $name = [System.Uri]::UnescapeDataString($f.BaseName)
                $result[$name] = ConvertTo-HashtableDeep $obj
            } catch {
                Write-Status ("Could not read character file '" + $f.Name + "': " + $_.Exception.Message) "Error"
            }
        }
        if ($result.Keys.Count -gt 0) { return $result }
    }
    # Fall back to the old single-file format -- e.g. this tool is being
    # opened against a campaign folder before server.js has had a chance
    # to run and migrate characters.json into Data/characters/.
    if (Test-Path $Script:CharsPath) {
        try {
            $content = Get-Content -Path $Script:CharsPath -Raw
            if (-not (Test-Empty $content)) {
                $chars = $content | ConvertFrom-Json -ErrorAction Stop
                $chars = ConvertTo-HashtableDeep $chars
                if ($chars) { return $chars }
            }
        } catch {
            Write-Status ("Could not read characters.json: " + $_.Exception.Message) "Error"
        }
    }
    return $result
}

# Writes the full {name: record} hashtable back out as one file per
# character under Data/characters/, matching server.js's per-character
# POST /characters/{name} storage. Any existing file whose name isn't in
# $Characters anymore is deleted, so this keeps the same "save the whole
# set" semantics the rest of the tool already relies on (renames show up
# as an add + delete, same as before).
function Save-Characters {
    param([hashtable]$Characters)
    if (-not (Test-Path $Script:CharsFolder)) {
        New-Item -ItemType Directory -Path $Script:CharsFolder -Force | Out-Null
    }

    $wanted = @{}
    foreach ($name in $Characters.Keys) {
        $wanted[(ConvertTo-HbUrlEncoded $name) + ".json"] = $true
    }
    $existing = Get-ChildItem -Path $Script:CharsFolder -Filter "*.json" -File -ErrorAction SilentlyContinue
    foreach ($f in $existing) {
        if (-not $wanted.ContainsKey($f.Name)) {
            try { Remove-Item -Path $f.FullName -Force } catch {
                Write-Status ("Could not remove stale character file '" + $f.Name + "': " + $_.Exception.Message) "Warning"
            }
        }
    }

    foreach ($name in $Characters.Keys) {
        $fileName = (ConvertTo-HbUrlEncoded $name) + ".json"
        $filePath = Join-Path $Script:CharsFolder $fileName
        $json = $Characters[$name] | ConvertTo-Json -Depth 20
        if (Test-Empty $json) { $json = "{}" }
        Set-Content -Path $filePath -Value $json -Encoding UTF8
    }
    Write-Status ("Saved " + $Characters.Keys.Count + " characters") "Success"
}

function New-DefaultCharacterSheet {
    param(
        [string]$Name,
        [string]$Race = "",
        [string]$ClassName = "",
        [int]$Level = 1,
        [bool]$IsSpellcaster = $false
    )
    return @{
        items = @()
        img = ""
        sheet = @{
            race = $Race
            subrace = ""
            gold = @{ cp = 0; sp = 0; gp = 0 }
            classes = @(@{
                name = $ClassName
                subclass = ""
                level = $Level
                isCaster = $IsSpellcaster
            })
            ac = 10
            hp = 10
            maxHp = 10
            tempHp = 0
            speed = 30
            initBonus = $null
            hitDice = "1d8"
            hitDiceUsed = 0
            deathSaves = @{ successes = 0; failures = 0 }
            inspiration = $false
            stats = @{ str = 10; dex = 10; con = 10; int = 10; wis = 10; cha = 10 }
            savesProficient = @{}
            skillsProficient = @{}
            skillsExpertise = @{}
            attuned = @("", "", "")
            spellbook = @{
                cantripsKnown = @()
                spellsKnown = @()
                spellsPrepared = @()
                spellcastingClass = ""
                concentratingOn = $null
            }
            slots = @{}
            usedSpellSlots = @(0,0,0,0,0,0,0,0,0)
            classResourcesUsed = @{}
            damageResistances = @()
            damageImmunities = @()
            damageVulnerabilities = @()
            conditionImmunities = @()
            conditions = @()
            turnActions = @{ action = $false; bonus = $false; reaction = $false; movement = $false }
            notes = ""
            description = @{
                personalityTraits = ""
                ideals = ""
                bonds = ""
                flaws = ""
                backstory = ""
                age = ""
                height = ""
                weight = ""
                eyes = ""
                hair = ""
                skin = ""
                alignment = ""
            }
        }
    }
}

# ============================================================
# NODE + CLOUDFLARED
# ============================================================

function Test-NodeInstalled {
    try {
        $result = & node --version 2>$null
        if ($LASTEXITCODE -eq 0) {
            return @{ Installed = $true; Version = $result }
        }
    } catch {}
    return @{ Installed = $false; Version = $null }
}

function Test-CloudflaredInstalled {
    $bundled = Join-Path $Script:DataFolder "cloudflared.exe"
    if (Test-Path $bundled) {
        return @{ Installed = $true; Path = $bundled; Bundled = $true }
    }
    try {
        $result = & cloudflared --version 2>$null
        if ($LASTEXITCODE -eq 0) {
            return @{ Installed = $true; Path = "cloudflared"; Bundled = $false }
        }
    } catch {}
    return @{ Installed = $false; Path = $null; Bundled = $false }
}

function Install-Cloudflared {
    Write-Status "Downloading Cloudflared..." "Info"
    $url = "https://github.com/cloudflare/cloudflared/releases/latest/download/cloudflared-windows-amd64.exe"
    $dest = Join-Path $Script:DataFolder "cloudflared.exe"
    try {
        Invoke-WebRequest -Uri $url -OutFile $dest -UseBasicParsing
        Write-Status "Cloudflared installed" "Success"
        return $true
    } catch {
        Write-Status ("Install failed: " + $_.Exception.Message) "Error"
        return $false
    }
}

# ============================================================
# TUNNEL SETTINGS (Quick vs Dedicated)
# ============================================================

function Load-TunnelSettings {
    $Script:TunnelMode          = "Quick"
    $Script:DedicatedTunnelName = ""
    $Script:DedicatedHostname   = ""
    if (-not (Test-Path $Script:TunnelSettingsPath)) { return }
    try {
        $cfg = Get-Content -Path $Script:TunnelSettingsPath -Raw | ConvertFrom-Json -ErrorAction Stop
        if ($cfg.TunnelMode -eq "Dedicated") { $Script:TunnelMode = "Dedicated" }
        if ($cfg.DedicatedTunnelName) { $Script:DedicatedTunnelName = [string]$cfg.DedicatedTunnelName }
        if ($cfg.DedicatedHostname)   { $Script:DedicatedHostname   = [string]$cfg.DedicatedHostname }
    } catch {
        Write-Status ("Could not read tunnel-settings.json: " + $_.Exception.Message) "Warning"
    }
}

function Save-TunnelSettings {
    param(
        [string]$TunnelMode,
        [string]$DedicatedTunnelName,
        [string]$DedicatedHostname
    )
    $Script:TunnelMode          = $TunnelMode
    $Script:DedicatedTunnelName = $DedicatedTunnelName
    $Script:DedicatedHostname   = $DedicatedHostname
    $cfg = [ordered]@{
        TunnelMode          = $TunnelMode
        DedicatedTunnelName = $DedicatedTunnelName
        DedicatedHostname   = $DedicatedHostname
    }
    try {
        ($cfg | ConvertTo-Json) | Set-Content -Path $Script:TunnelSettingsPath -Encoding UTF8
        Write-Status "Tunnel settings saved" "Success"
    } catch {
        Write-Status ("Failed to save tunnel settings: " + $_.Exception.Message) "Error"
    }
}

# ============================================================
# SERVER PROCESS
# ============================================================

function Start-CampaignServer {
    param([bool]$WithTunnel = $false)
    if ($Script:ServerProcess -and -not $Script:ServerProcess.HasExited) {
        Show-ErrorDialog -Message "Server already running"
        return
    }
    $node = Test-NodeInstalled
    if (-not $node.Installed) {
        Show-ErrorDialog -Message "Node.js not installed"
        return
    }
    if (-not (Test-Path $Script:ServerPath)) {
        Show-ErrorDialog -Message "server.js not found"
        return
    }
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = "node"
    # Absolute path avoids any ambiguity between the process's working
    # directory and where server.js actually lives after a folder move.
    $psi.Arguments = '"' + $Script:ServerPath + '"'
    $psi.WorkingDirectory = $Script:DataFolder
    $psi.UseShellExecute = $true
    $psi.CreateNoWindow = $false
    try {
        $Script:ServerProcess = [System.Diagnostics.Process]::Start($psi)
        Write-Status ("Server started PID " + $Script:ServerProcess.Id) "Success"
        Start-Sleep -Milliseconds 400
        # The node console window steals focus when it opens -- pull the
        # Manager window back to the foreground. Toggling TopMost is the
        # reliable way to force this even though Windows normally blocks
        # background processes from stealing focus back.
        if ($Script:MainForm -and -not $Script:MainForm.IsDisposed) {
            $Script:MainForm.Activate()
            $Script:MainForm.TopMost = $true
            $Script:MainForm.TopMost = $false
        }
        Start-Sleep -Milliseconds 1100
        if ($WithTunnel) {
            Start-CloudflareTunnel
        }
        Update-ServerStatus
    } catch {
        Write-Status ("Server start failed: " + $_.Exception.Message) "Error"
    }
}

function Stop-CampaignServer {
    if ($Script:TunnelProcess -and -not $Script:TunnelProcess.HasExited) {
        try { $Script:TunnelProcess.Kill() } catch {}
        $Script:TunnelProcess = $null
        $Script:TunnelUrl = ""
        Write-Status "Tunnel stopped" "Success"
    }
    if ($Script:ServerProcess -and -not $Script:ServerProcess.HasExited) {
        try { $Script:ServerProcess.Kill() } catch {}
        $Script:ServerProcess = $null
        Write-Status "Server stopped" "Success"
    }
    Update-ServerStatus
}

function Start-CloudflareTunnel {
    # Dedicated tunnels are user-configured (named + DNS-routed via
    # `cloudflared tunnel create` / config.yml) and should never fall
    # back to spinning up a throwaway quick tunnel alongside them.
    if ($Script:TunnelMode -eq "Dedicated") {
        Start-DedicatedCloudflareTunnel
        return
    }
    $cf = Test-CloudflaredInstalled
    if (-not $cf.Installed) {
        Show-ErrorDialog -Message "Cloudflared not installed"
        return
    }
    Write-Status "Starting quick tunnel..." "Info"
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = $cf.Path
    $psi.Arguments = "tunnel --url http://localhost:3000"
    $psi.WorkingDirectory = $Script:DataFolder
    $psi.UseShellExecute = $false
    $psi.RedirectStandardError = $true
    $psi.RedirectStandardOutput = $true
    $psi.CreateNoWindow = $true
    try {
        $Script:TunnelProcess = [System.Diagnostics.Process]::Start($psi)
        $timeout = 30
        $elapsed = 0
        $found = $false
        while (-not $found -and $elapsed -lt $timeout -and -not $Script:TunnelProcess.HasExited) {
            Start-Sleep -Milliseconds 500
            $elapsed += 0.5
            $line = $Script:TunnelProcess.StandardError.ReadLine()
            if ($line -and $line -match 'https://[a-z0-9\-]+\.trycloudflare\.com') {
                $Script:TunnelUrl = $matches[0]
                Write-Status ("Tunnel URL: " + $Script:TunnelUrl) "Success"
                try {
                    Set-Clipboard -Value $Script:TunnelUrl
                    Write-Status "URL copied to clipboard" "Success"
                } catch {}
                $found = $true
                Update-ServerStatus
            }
        }
        if (-not $found) {
            Write-Status "Tunnel URL timeout (30s)" "Warning"
        }
    } catch {
        Write-Status ("Tunnel failed: " + $_.Exception.Message) "Error"
    }
}

function Start-DedicatedCloudflareTunnel {
    $cf = Test-CloudflaredInstalled
    if (-not $cf.Installed) {
        Show-ErrorDialog -Message "Cloudflared not installed"
        return
    }
    if (-not $Script:DedicatedTunnelName) {
        Show-ErrorDialog -Message "No dedicated tunnel name configured. Set it under Tunnel Settings first."
        return
    }
    Write-Status ("Starting dedicated tunnel '" + $Script:DedicatedTunnelName + "'...") "Info"
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = $cf.Path
    # No --url here -- routing to localhost:3000 comes from the tunnel's
    # own config.yml/ingress rules, which the user sets up out-of-band.
    $psi.Arguments = "tunnel run " + $Script:DedicatedTunnelName
    $psi.WorkingDirectory = $Script:DataFolder
    $psi.UseShellExecute = $false
    $psi.RedirectStandardError = $true
    $psi.RedirectStandardOutput = $true
    $psi.CreateNoWindow = $true
    try {
        $Script:TunnelProcess = [System.Diagnostics.Process]::Start($psi)
        Start-Sleep -Milliseconds 1500
        if ($Script:TunnelProcess.HasExited) {
            Write-Status "Dedicated tunnel exited immediately -- check the cloudflared tunnel name/config" "Error"
            $Script:TunnelProcess = $null
            return
        }
        if ($Script:DedicatedHostname) {
            $cleanHost = ($Script:DedicatedHostname.Trim() -replace '^https?://', '')
            $Script:TunnelUrl = "https://" + $cleanHost
            try {
                Set-Clipboard -Value $Script:TunnelUrl
                Write-Status "URL copied to clipboard" "Success"
            } catch {}
        } else {
            $Script:TunnelUrl = "(dedicated tunnel running -- hostname not set in Tunnel Settings)"
        }
        Write-Status ("Dedicated tunnel connected: " + $Script:TunnelUrl) "Success"
        Update-ServerStatus
    } catch {
        Write-Status ("Dedicated tunnel failed: " + $_.Exception.Message) "Error"
    }
}
# ============================================================
# HOMEBREW
# ============================================================

function Get-HomebrewFiles {
    $result = @()
    if (Test-Path $Script:HomebrewPath) {
        Get-ChildItem -Path $Script:HomebrewPath -File | ForEach-Object {
            $isDisabled = $_.Name -like "*.disabled"
            $displayName = $_.Name
            if ($isDisabled) {
                $displayName = $_.Name -replace '\.disabled$', ''
            }
            $sizeKb = [System.Math]::Round($_.Length / 1024, 1)
            $result += @{
                DisplayName = $displayName
                FullPath = $_.FullName
                Folder = "homebrew"
                Enabled = -not $isDisabled
                Size = $sizeKb
                Modified = $_.LastWriteTime
            }
        }
    }
    $magicPath = $Script:HomebrewMagicPath
    $magicDis = $Script:HomebrewMagicPath + ".disabled"
    if (Test-Path $magicPath) {
        $f = Get-Item $magicPath
        $sizeKb = [System.Math]::Round($f.Length / 1024, 1)
        $result += @{
            DisplayName = "homebrew_magicitems.json"
            FullPath = $magicPath
            Folder = "Data"
            Enabled = $true
            Size = $sizeKb
            Modified = $f.LastWriteTime
        }
    } elseif (Test-Path $magicDis) {
        $f = Get-Item $magicDis
        $sizeKb = [System.Math]::Round($f.Length / 1024, 1)
        $result += @{
            DisplayName = "homebrew_magicitems.json"
            FullPath = $magicDis
            Folder = "Data"
            Enabled = $false
            Size = $sizeKb
            Modified = $f.LastWriteTime
        }
    }
    return $result | Sort-Object -Property DisplayName
}

function Toggle-HomebrewFile {
    param([string]$FullPath, [bool]$Enable)
    if (-not (Test-Path $FullPath)) {
        Write-Status "File not found" "Error"
        return $false
    }
    if ($Enable) {
        if ($FullPath -like "*.disabled") {
            $newPath = $FullPath -replace '\.disabled$', ''
            $newName = [System.IO.Path]::GetFileName($newPath)
            Rename-Item -Path $FullPath -NewName $newName -Force
            Write-Status ("Enabled: " + $newName) "Success"
        }
    } else {
        if ($FullPath -notlike "*.disabled") {
            $newName = [System.IO.Path]::GetFileName($FullPath) + ".disabled"
            Rename-Item -Path $FullPath -NewName $newName -Force
            Write-Status ("Disabled: " + [System.IO.Path]::GetFileName($FullPath)) "Success"
        }
    }
    return $true
}

function Import-HomebrewFile {
    $dlg = New-Object System.Windows.Forms.OpenFileDialog
    $dlg.Filter = "JSON Files (*.json)|*.json"
    $dlg.Title = "Import Homebrew"
    if ($dlg.ShowDialog() -ne [System.Windows.Forms.DialogResult]::OK) {
        return $null
    }
    $src = $dlg.FileName
    $fname = [System.IO.Path]::GetFileName($src)
    $destFolder = $Script:HomebrewPath
    if (-not (Test-Path $destFolder)) {
        New-Item -ItemType Directory -Path $destFolder -Force | Out-Null
    }
    $dest = Join-Path $destFolder $fname
    if (Test-Path $dest) {
        if (-not (Show-ConfirmDialog -Message "File exists. Overwrite?")) {
            return $null
        }
    }
    try {
        $content = Get-Content -Path $src -Raw
        $null = $content | ConvertFrom-Json -ErrorAction Stop
    } catch {
        Show-ErrorDialog -Message "Not valid JSON"
        return $null
    }
    Copy-Item -Path $src -Destination $dest -Force
    Write-Status ("Imported: " + $fname) "Success"
    return $dest
}

function Preview-HomebrewFile {
    param([string]$FullPath)
    if (-not (Test-Path $FullPath)) { return "(file not found)" }
    try {
        $content = Get-Content -Path $FullPath -Raw
        if (Test-Empty $content) { return "(empty)" }
        try {
            $json = $content | ConvertFrom-Json -ErrorAction Stop
            $lines = @()
            if ($json.races) { $lines += ("Races: " + $json.races.Count) }
            if ($json.feats) { $lines += ("Feats: " + $json.feats.Count) }
            if ($json.spells) { $lines += ("Spells: " + $json.spells.Count) }
            if ($json.classes) { $lines += ("Classes: " + $json.classes.Count) }
            if ($json.subclasses) { $lines += ("Subclasses: " + $json.subclasses.Count) }
            if ($json.classfeatures) { $lines += ("Class Features: " + $json.classfeatures.Count) }
            if ($json -is [array]) {
                $lines += ("Total items: " + $json.Count)
                $names = @()
                $i = 0
                foreach ($item in $json) {
                    if ($i -ge 5) { break }
                    if ($item.name) { $names += ("  - " + $item.name) }
                    $i++
                }
                if ($names.Count -gt 0) {
                    $lines += ""
                    $lines += "First items:"
                    $lines += $names
                }
            }
            if ($json.source) {
                $lines += ""
                $lines += ("Source: " + $json.source)
            }
            if ($lines.Count -eq 0) {
                $maxLen = 500
                if ($content.Length -lt $maxLen) { $maxLen = $content.Length }
                $lines += "(JSON structure not recognized)"
                $lines += ""
                $lines += "First chars:"
                $lines += $content.Substring(0, $maxLen)
            }
            return ($lines -join "`r`n")
        } catch {
            $maxLen = 500
            if ($content.Length -lt $maxLen) { $maxLen = $content.Length }
            $preview = $content.Substring(0, $maxLen)
            return "(not valid JSON)`r`n`r`n$preview"
        }
    } catch {
        return ("Error: " + $_.Exception.Message)
    }
}

# ============================================================
# HOMEBREW COMPENDIUM IMPORT/CONVERT
#
# Converts a flat "compendium export" JSON -- an array of items shaped
# like { name, description, properties: { Category, Level, School, ... },
# publisher, book }, the format widely used by 5e spell/feat/etc. card
# generator sites -- into the { source, <type>: [...] } shape server.js
# and index.html expect under CampaignData/homebrew/homebrew_<type>.json.
#
# Spells and Feats get fully field-mapped (level, school, range,
# components, duration, ritual, prerequisite, etc. all parsed out).
# Races/Classes/Subclasses/Class Features don't have a well-defined
# schema in this tool yet, so they fall back to a best-effort wrap
# (full text kept as a single feature/desc entry) -- still visible
# in-app, just not broken out level-by-level.
# ============================================================

$Script:HbCategoryMap = @{
    "spells"          = "spells"
    "spell"           = "spells"
    "feats"           = "feats"
    "feat"            = "feats"
    "races"           = "races"
    "race"            = "races"
    "species"         = "races"
    "subraces"        = "races"
    "classes"         = "classes"
    "class"           = "classes"
    "subclasses"      = "subclasses"
    "subclass"        = "subclasses"
    "archetypes"      = "subclasses"
    "archetype"       = "subclasses"
    "class features"  = "classfeatures"
    "classfeatures"   = "classfeatures"
    "class feature"   = "classfeatures"
    "magic items"     = "magicitems"
    "magic item"      = "magicitems"
    "magicitems"      = "magicitems"
    "wondrous items"  = "magicitems"
    "wondrous item"   = "magicitems"
}

function Get-HbProp {
    param($Properties, [string[]]$Names)
    if (-not $Properties) { return $null }
    # ConvertFrom-Json in Windows PowerShell 5.1 (powershell.exe -- what this
    # app launches) returns PSCustomObject, which does NOT support ['Key']
    # string indexing the way a Hashtable does; that indexing silently fails
    # and returns nothing, so every property lookup here was coming back
    # empty regardless of what the JSON actually contained. Handle both
    # shapes explicitly instead of assuming a hashtable-style indexer.
    foreach ($n in $Names) {
        $v = $null
        if ($Properties -is [System.Collections.IDictionary]) {
            if ($Properties.Contains($n)) { $v = $Properties[$n] }
        } else {
            $prop = $Properties.PSObject.Properties[$n]
            if ($prop) { $v = $prop.Value }
        }
        if ($null -ne $v -and "$v".Trim().Length -gt 0) { return $v }
    }
    return $null
}

function ConvertTo-CleanText {
    param([string]$Text)
    if (Test-Empty $Text) { return "" }
    $t = $Text -replace '\r\n', "`n"
    $t = $t -replace '[ \t]+', ' '
    $t = $t -replace '\n{3,}', "`n`n"
    return $t.Trim()
}

# Finds where a spell's stat-block header (casting time/range/components/
# duration) ends inside the raw description blob, so the remaining prose
# can be used as the actual description without repeating info that's
# already been pulled into structured fields. Takes the furthest-right
# match among the header fields since they can appear in any order (or
# be missing entirely, e.g. when Casting Time only lives in `properties`).
function Get-HbStatBlockEnd {
    param([string]$Text)
    $lastEnd = 0
    $patterns = @(
        'Casting Time:\s*[^\r\n]+?(?=\s+(Range:|Components:|Duration:|$))',
        'Range:\s*[^\r\n]+?(?=\s+(Components:|Duration:|Casting Time:|$))',
        'Components:\s*[^\r\n]+?(?=\s+(Duration:|Casting Time:|Range:|$))',
        'Duration:\s*(Instantaneous|Until dispelled|Special|(Concentration,?\s*up to\s*)?\d+\s*(action|bonus action|reaction|round|minute|hour|day|week)s?)'
    )
    foreach ($pat in $patterns) {
        $m = [regex]::Match($Text, $pat)
        if ($m.Success) {
            $end = $m.Index + $m.Length
            if ($end -gt $lastEnd) { $lastEnd = $end }
        }
    }
    return $lastEnd
}

function Split-HbHigherLevels {
    param([string]$Text)
    $m = [regex]::Match($Text, '(?is)At Higher Levels\.?\s*(.+)$')
    if ($m.Success) {
        $body = $Text.Substring(0, $m.Index).Trim()
        $higher = $m.Groups[1].Value.Trim()
        return @{ Body = $body; Higher = $higher }
    }
    return @{ Body = $Text.Trim(); Higher = "" }
}

function ConvertTo-HomebrewSpellItem {
    param($Item)
    $props = $Item.properties
    $rawDesc = ConvertTo-CleanText $Item.description

    $levelRaw = Get-HbProp $props @('Level')
    $levelInt = 0
    if ($null -ne $levelRaw) { [void][int]::TryParse("$levelRaw", [ref]$levelInt) }

    $school = Get-HbProp $props @('School')
    if ($school) { $school = ("$school").Trim().ToLower() }

    $range = Get-HbProp $props @('data-RangeAoe', 'Range')
    $components = Get-HbProp $props @('Components')
    $castingTime = Get-HbProp $props @('Casting Time')
    $dndClass = Get-HbProp $props @('Classes', 'Class')

    $statEnd = Get-HbStatBlockEnd -Text $rawDesc
    $body = $rawDesc
    if ($statEnd -gt 0 -and $statEnd -lt $rawDesc.Length) {
        $body = $rawDesc.Substring($statEnd).Trim()
    }
    $split = Split-HbHigherLevels -Text $body

    $durationMatch = [regex]::Match($rawDesc, 'Duration:\s*(Instantaneous|Until dispelled|Special|(?:Concentration,?\s*up to\s*)?\d+\s*(?:action|bonus action|reaction|round|minute|hour|day|week)s?)')
    $duration = ""
    if ($durationMatch.Success) { $duration = $durationMatch.Groups[1].Value.Trim() }

    $ritual = "no"
    if ($rawDesc -match '-level\s+[a-zA-Z\s]+\(ritual\)') { $ritual = "yes" }

    return [ordered]@{
        name         = $Item.name
        level_int    = $levelInt
        school       = $school
        range        = $range
        components   = $components
        casting_time = $castingTime
        duration     = $duration
        ritual       = $ritual
        dnd_class    = $dndClass
        desc         = $split.Body
        higher_level = $split.Higher
    }
}

function ConvertTo-HomebrewFeatItem {
    param($Item)
    $props = $Item.properties
    $rawDesc = ConvertTo-CleanText $Item.description

    $prereq = Get-HbProp $props @('Prerequisite', 'Prereq', 'Prerequisites')
    $desc = $rawDesc
    if (-not $prereq) {
        $m = [regex]::Match($rawDesc, '(?i)^\s*Prerequisite:\s*([^\r\n\.]+)\.?\s*')
        if ($m.Success) {
            $prereq = $m.Groups[1].Value.Trim()
            $desc = $rawDesc.Substring($m.Index + $m.Length).Trim()
        }
    }
    return [ordered]@{
        name         = $Item.name
        prerequisite = $prereq
        desc         = $desc
    }
}

# Pulls the text between a start label and whichever of the given end
# labels appears first after it -- used for the standard 5e class
# front-matter block (Hit Dice / Proficiencies / Starting Equipment),
# which is near-universally formatted this way across homebrew classes.
function Get-HbTextBetween {
    param([string]$Text, [string]$StartLabel, [string[]]$EndLabels)
    $startIdx = $Text.IndexOf($StartLabel)
    if ($startIdx -lt 0) { return "" }
    $from = $startIdx + $StartLabel.Length
    $endIdx = $Text.Length
    foreach ($lbl in $EndLabels) {
        $i = $Text.IndexOf($lbl, $from)
        if ($i -ge 0 -and $i -lt $endIdx) { $endIdx = $i }
    }
    return $Text.Substring($from, $endIdx - $from).Trim([char[]](" ", "."))
}

# Best-effort heuristic that inserts "### Feature Name" markdown headers
# ahead of class/subclass feature descriptions, so index.html's
# parseClassFeaturesByLevel() can break them out per-level like a native
# entry. Detects a feature name by looking for a short run of Capitalized
# Words immediately followed by a common feature-opening phrase ("As an
# action", "At 2nd level", "Starting at 3rd level", etc). This catches
# most named features in a typical homebrew class writeup, but ones whose
# text doesn't open with a phrase like that (e.g. "Conquered Curse
# Through unfortunate circumstances...") won't get split out on their
# own -- they just stay folded into the surrounding text. Nothing is
# ever discarded either way, only the header markers are best-effort.
function Format-HbClassFeatures {
    param([string]$Text)
    if (Test-Empty $Text) { return "" }
    $Text = [regex]::Replace($Text, '^Class Features\s+As (a|an)\s+\w+,\s+you gain the following class features,?\s+which (are|is) summarized in the [^.]+\.\s*', '')
    $triggers = '(?:As an action|As a bonus action|As a reaction|Starting at \d+\w{0,2} level|Beginning at \d+\w{0,2} level|At \d+\w{0,2} level|Once you reach \d+\w{0,2} level|When you reach \d+\w{0,2} level)'
    $pattern = "(?<name>(?:[A-Z][a-zA-Z'-]*\s*){1,5}?)(?=\s+$triggers)"
    $evaluator = [System.Text.RegularExpressions.MatchEvaluator]{
        param($m)
        return "`n`n### " + $m.Groups['name'].Value.Trim() + "`n"
    }
    $result = [regex]::Replace($Text, $pattern, $evaluator)
    return $result.Trim()
}

function ConvertTo-HomebrewClassItem {
    param($Item)
    $raw = ConvertTo-CleanText $Item.description

    $hitDice   = Get-HbTextBetween $raw 'Hit Dice:' @('Hit Points at 1st Level:', 'Hit Points at Higher Levels:', 'Proficiencies')
    $hpFirst   = Get-HbTextBetween $raw 'Hit Points at 1st Level:' @('Hit Points at Higher Levels:', 'Proficiencies')
    $hpHigher  = Get-HbTextBetween $raw 'Hit Points at Higher Levels:' @('Proficiencies', 'Armor:')
    $armor     = Get-HbTextBetween $raw 'Armor:' @('Weapons:', 'Tools:', 'Saving Throws:')
    $weapons   = Get-HbTextBetween $raw 'Weapons:' @('Tools:', 'Saving Throws:', 'Skills:')
    $tools     = Get-HbTextBetween $raw 'Tools:' @('Saving Throws:', 'Skills:')
    $saves     = Get-HbTextBetween $raw 'Saving Throws:' @('Skills:', 'Starting Equipment')
    $skills    = Get-HbTextBetween $raw 'Skills:' @('Starting Equipment', 'Class Features')
    $equipment = Get-HbTextBetween $raw 'Starting Equipment' @('Multiclassing', 'Class Features')

    # Flavor text is everything before the "Quick Build"/"Hit Points" block
    $flavorMatch = [regex]::Match($raw, '(Quick Build|Hit Points\s*Hit Dice:)')
    $flavor = $raw
    if ($flavorMatch.Success) { $flavor = $raw.Substring(0, $flavorMatch.Index).Trim() }

    # Class Features section runs from its marker to the end of the item
    $cfMatch = [regex]::Match($raw, 'Class Features\s+As (a|an)\s')
    $featuresBody = ""
    if ($cfMatch.Success) { $featuresBody = $raw.Substring($cfMatch.Index).Trim() }
    $featuresMd = Format-HbClassFeatures -Text $featuresBody

    $desc = $flavor
    if ($featuresMd) { $desc = ($desc + "`n`n" + $featuresMd).Trim() }

    return [ordered]@{
        name               = $Item.name
        hit_die            = $hitDice
        hp_first_level     = $hpFirst
        hp_higher_levels   = $hpHigher
        prof_armor         = $armor
        prof_weapons       = $weapons
        prof_tools         = $tools
        prof_saving_throws = $saves
        prof_skills        = $skills
        starting_equipment = $equipment
        desc               = $desc
    }
}

# Subclasses and standalone class-feature entries don't have the
# hit-dice/proficiencies front matter a base class does -- just run the
# same feature-header heuristic over the whole description.
function ConvertTo-HomebrewSubclassOrFeatureItem {
    param($Item)
    $raw = ConvertTo-CleanText $Item.description
    $formatted = Format-HbClassFeatures -Text $raw
    if (Test-Empty $formatted) { $formatted = $raw }
    return [ordered]@{
        name = $Item.name
        desc = $formatted
    }
}

# Race trait blocks follow a much stricter pattern than class features:
# "TraitName. Sentence(s)." repeated, e.g. "Darkvision. You have superior
# vision..." A candidate is only treated as a trait name if it sits
# immediately after a sentence boundary (a preceding ". " or ": ") and
# consists ENTIRELY of 1-4 Title-Case words up to the next period. That
# anchoring is what keeps this from false-positiving on things like
# "You are a Humanoid." or "Your size is Medium." -- those words aren't
# preceded by a sentence boundary, they're mid-sentence, so they're never
# even attempted as a match.
$Script:HbRaceAnchorNames = @('Ability Score Increase', 'Creature Type', 'Age', 'Alignment', 'Size', 'Speed', 'Darkvision', 'Languages')

function Find-HbRaceTraitsStart {
    param([string]$Text)
    $best = -1
    foreach ($name in $Script:HbRaceAnchorNames) {
        $pat = "(?:\A|(?<=[.:]\s))" + [regex]::Escape($name) + "\.(?=\s)"
        $m = [regex]::Match($Text, $pat)
        if ($m.Success -and ($best -lt 0 -or $m.Index -lt $best)) { $best = $m.Index }
    }
    return $best
}

function ConvertTo-HomebrewRaceItem {
    param($Item)
    $raw = ConvertTo-CleanText $Item.description

    $start = Find-HbRaceTraitsStart -Text $raw
    $flavor = $raw
    $traitsBody = ""
    if ($start -ge 0) {
        $flavor = $raw.Substring(0, $start).Trim()
        $traitsBody = $raw.Substring($start).Trim()
    }

    $features = @()
    if ($traitsBody) {
        $pattern = "(?:\A|(?<=[.:]\s))(?<name>[A-Z][a-zA-Z]*(?:\s[A-Z][a-zA-Z]*){0,3})\.(?=\s)"
        $traitMatches = [regex]::Matches($traitsBody, $pattern)
        for ($i = 0; $i -lt $traitMatches.Count; $i++) {
            $m = $traitMatches[$i]
            $fname = $m.Groups['name'].Value.Trim()
            $descStart = $m.Index + $m.Length
            $descEnd = $traitsBody.Length
            if ($i + 1 -lt $traitMatches.Count) { $descEnd = $traitMatches[$i + 1].Index }
            $fdesc = $traitsBody.Substring($descStart, $descEnd - $descStart).Trim()
            $features += @{ name = $fname; desc = $fdesc }
        }
    }

    $desc = $flavor
    if ((Test-Empty $desc) -and $traitsBody) { $desc = $traitsBody }

    return [ordered]@{
        name     = $Item.name
        desc     = $desc
        features = $features
    }
}

# Best-effort fallback for categories without a well-defined schema in
# this tool yet (Races/Classes/Subclasses/Class Features). Keeps the
# full text as a single feature entry so it's at least visible in-app,
# even though it won't be broken out level-by-level like a native entry.
function ConvertTo-HomebrewMagicItem {
    param($Item)
    $props = $Item.properties
    $desc = ConvertTo-CleanText $Item.description

    $rarity = Get-HbProp $props @('Rarity')
    if ($rarity) { $rarity = ("$rarity").Trim().ToLower() -replace '\s+', '' }

    $attuneRaw = Get-HbProp $props @('Attunement', 'Requires Attunement')
    $requiresAttunement = $false
    if ($attuneRaw -and "$attuneRaw" -match '(?i)^(yes|true|requires)') { $requiresAttunement = $true }

    $cost = Get-HbProp $props @('Cost', 'Value', 'Price')

    $weightRaw = Get-HbProp $props @('Weight')
    $weight = 0
    if ($null -ne $weightRaw) { [void][double]::TryParse("$weightRaw", [ref]$weight) }

    $type = Get-HbProp $props @('Type', 'Item Type')
    if (-not $type) { $type = "Magic Item" }

    return [ordered]@{
        name                 = $Item.name
        category             = $type
        rarity               = $rarity
        requires_attunement  = $requiresAttunement
        cost                 = $cost
        weight               = $weight
        desc                 = $desc
    }
}

function ConvertTo-HomebrewGenericItem {
    param($Item)
    $desc = ConvertTo-CleanText $Item.description
    return [ordered]@{
        name     = $Item.name
        desc     = $desc
        features = @(@{ name = $Item.name; desc = $desc })
    }
}

# Merges newly-converted items into whatever's already in the destination
# file, keyed by name (case-insensitive). Re-importing the same compendium
# updates existing entries in place instead of duplicating them.
function Merge-HbItems {
    param([array]$Existing, [array]$NewItems)
    $byName = [ordered]@{}
    foreach ($e in $Existing) {
        if ($e.name) { $byName[("$($e.name)").ToLower()] = $e }
    }
    $added = 0
    $updated = 0
    foreach ($n in $NewItems) {
        if (-not $n.name) { continue }
        $key = ("$($n.name)").ToLower()
        if ($byName.Contains($key)) { $updated++ } else { $added++ }
        $byName[$key] = $n
    }
    return @{ Items = @($byName.Values); Added = $added; Updated = $updated }
}

function Convert-HomebrewCompendiumFile {
    param(
        [string]$SourcePath,
        [string]$SourceLabel = "Homebrew"
    )
    if (-not (Test-Path $SourcePath)) {
        Show-ErrorDialog -Message "File not found"
        return $null
    }
    try {
        $raw = Get-Content -Path $SourcePath -Raw
        $json = $raw | ConvertFrom-Json -ErrorAction Stop
    } catch {
        Show-ErrorDialog -Message ("Not valid JSON: " + $_.Exception.Message)
        return $null
    }

    $items = @()
    if ($json -is [array]) {
        $items = $json
    } else {
        # Some exports wrap the list under a key like "items" or "cards"
        # instead of being a bare array -- use the first array-valued
        # property found.
        $prop = $json.PSObject.Properties | Where-Object { $_.Value -is [array] } | Select-Object -First 1
        if ($prop) { $items = $prop.Value }
    }
    if (-not $items -or $items.Count -eq 0) {
        Show-ErrorDialog -Message "No items found in that file (expected a JSON array)."
        return $null
    }

    $buckets = @{}
    $skipped = @{}
    foreach ($item in $items) {
        $cat = Get-HbProp $item.properties @('Category')
        if (-not $cat) { $cat = "" }
        $key = $Script:HbCategoryMap["$($cat.ToString().Trim().ToLower())"]
        if (-not $key) {
            $label = "(no category)"
            if ($cat) { $label = $cat }
            if (-not $skipped.Contains($label)) { $skipped[$label] = 0 }
            $skipped[$label]++
            continue
        }
        if (-not $buckets.Contains($key)) { $buckets[$key] = @() }
        $converted = switch ($key) {
            "spells"        { ConvertTo-HomebrewSpellItem -Item $item }
            "feats"         { ConvertTo-HomebrewFeatItem -Item $item }
            "races"         { ConvertTo-HomebrewRaceItem -Item $item }
            "classes"       { ConvertTo-HomebrewClassItem -Item $item }
            "subclasses"    { ConvertTo-HomebrewSubclassOrFeatureItem -Item $item }
            "classfeatures" { ConvertTo-HomebrewSubclassOrFeatureItem -Item $item }
            "magicitems"    { ConvertTo-HomebrewMagicItem -Item $item }
            default         { ConvertTo-HomebrewGenericItem -Item $item }
        }
        $buckets[$key] += $converted
    }

    if (-not (Test-Path $Script:HomebrewPath)) {
        New-Item -ItemType Directory -Path $Script:HomebrewPath -Force | Out-Null
    }

    $summary = [ordered]@{}
    foreach ($type in $buckets.Keys) {
        $destPath = Join-Path $Script:HomebrewPath ("homebrew_" + $type + ".json")
        $existing = @()
        if (Test-Path $destPath) {
            try {
                $existingJson = Get-Content -Path $destPath -Raw | ConvertFrom-Json -ErrorAction Stop
                if ($existingJson.$type -is [array]) { $existing = $existingJson.$type }
            } catch {}
        }
        $merge = Merge-HbItems -Existing $existing -NewItems $buckets[$type]
        $outObj = [ordered]@{ source = $SourceLabel }
        $outObj[$type] = $merge.Items
        try {
            ($outObj | ConvertTo-Json -Depth 10) | Set-Content -Path $destPath -Encoding UTF8
            $summary[$type] = @{ Added = $merge.Added; Updated = $merge.Updated; Total = $merge.Items.Count }
            Write-Status ("Converted " + $type + ": " + $merge.Added + " new, " + $merge.Updated + " updated (" + $merge.Items.Count + " total)") "Success"
        } catch {
            Write-Status ("Failed to write homebrew_" + $type + ".json: " + $_.Exception.Message) "Error"
        }
    }

    if ($skipped.Count -gt 0) {
        foreach ($label in $skipped.Keys) {
            Write-Status ("Skipped " + $skipped[$label] + " item(s) with unrecognized category '" + $label + "'") "Warning"
        }
    }

    return @{ Summary = $summary; Skipped = $skipped }
}

# ============================================================
# DATA FILE SUMMARY (mirrors server.js's SPLIT_DEFAULTS/SPLIT_ROUTES)
# ============================================================

function Get-DataFileSummary {
    $rows = @()
    foreach ($label in $Script:KnownDataFiles.Keys) {
        $p = $Script:KnownDataFiles[$label]
        if (Test-Path $p -PathType Container) {
            # Per-record folder store (currently just Characters) -- report
            # file count and combined size instead of treating it like a
            # single JSON file, and fall back to the legacy single-file
            # path (if any) so a not-yet-migrated campaign doesn't show
            # this row as missing.
            $files = Get-ChildItem -Path $p -Filter "*.json" -File -ErrorAction SilentlyContinue
            if ($files -and $files.Count -gt 0) {
                $totalKb = [System.Math]::Round((($files | Measure-Object -Property Length -Sum).Sum) / 1024, 2)
                $newest = ($files | Sort-Object LastWriteTime -Descending | Select-Object -First 1).LastWriteTime
                $rows += [PSCustomObject]@{
                    Label    = $label
                    Path     = $p
                    Exists   = $true
                    SizeKb   = $totalKb
                    Modified = $newest
                    Count    = $files.Count
                }
                continue
            }
            if ($label -eq "Characters" -and (Test-Path $Script:CharsPath)) {
                $f = Get-Item $Script:CharsPath
                $rows += [PSCustomObject]@{
                    Label    = $label
                    Path     = $Script:CharsPath
                    Exists   = $true
                    SizeKb   = [System.Math]::Round($f.Length / 1024, 2)
                    Modified = $f.LastWriteTime
                    Count    = $null
                }
                continue
            }
            $rows += [PSCustomObject]@{
                Label    = $label
                Path     = $p
                Exists   = $false
                SizeKb   = 0
                Modified = $null
                Count    = 0
            }
        } elseif (Test-Path $p) {
            $f = Get-Item $p
            $sizeKb = [System.Math]::Round($f.Length / 1024, 2)
            $rows += [PSCustomObject]@{
                Label    = $label
                Path     = $p
                Exists   = $true
                SizeKb   = $sizeKb
                Modified = $f.LastWriteTime
                Count    = $null
            }
        } else {
            $rows += [PSCustomObject]@{
                Label    = $label
                Path     = $p
                Exists   = $false
                SizeKb   = 0
                Modified = $null
                Count    = $null
            }
        }
    }
    return $rows
}

# ============================================================
# REFERENCE DATA SOURCES (open5e API URL overrides)
#
# index.html's "Fetch All Data" button pulls SRD spells/feats/races/etc.
# from hardcoded api.open5e.com URLs. This lets that be overridden per
# campaign -- e.g. if open5e renames/moves an endpoint, or the user wants
# to point at a mirror -- without hand-editing index.html. Overrides are
# saved to Data/reference_sources.json; index.html reads them via
# GET /reference-sources and falls back to its own defaults if the file
# is missing or a given type isn't overridden.
# ============================================================

$Script:RefSourceDefaults = [ordered]@{
    spells      = "https://api.open5e.com/v2/spells/?limit=200"
    feats       = "https://api.open5e.com/v2/feats/?limit=200"
    magicitems  = "https://api.open5e.com/v2/magicitems/?limit=200"
    races       = "https://api.open5e.com/v2/species/?limit=100"
    backgrounds = "https://api.open5e.com/v2/backgrounds/?limit=200"
    conditions  = "https://api.open5e.com/v2/conditions/?limit=50"
    classes     = "https://api.open5e.com/v2/classes/?limit=200"
}
$Script:RefSourcesPath = Join-Path $Script:DataFolder "Data\reference_sources.json"

function Get-RefSources {
    $result = [ordered]@{}
    foreach ($k in $Script:RefSourceDefaults.Keys) { $result[$k] = $Script:RefSourceDefaults[$k] }
    if (Test-Path $Script:RefSourcesPath) {
        try {
            $saved = Get-Content -Path $Script:RefSourcesPath -Raw | ConvertFrom-Json -ErrorAction Stop
            foreach ($k in $Script:RefSourceDefaults.Keys) {
                $v = $saved.$k
                if ($v -and "$v".Trim().Length -gt 0) { $result[$k] = "$v".Trim() }
            }
        } catch {
            Write-Status ("Could not read reference_sources.json: " + $_.Exception.Message) "Warning"
        }
    }
    return $result
}

function Save-RefSources {
    param([hashtable]$Sources)
    $dataDir = Join-Path $Script:DataFolder "Data"
    if (-not (Test-Path $dataDir)) { New-Item -ItemType Directory -Path $dataDir -Force | Out-Null }
    $ordered = [ordered]@{}
    foreach ($k in $Script:RefSourceDefaults.Keys) {
        $ordered[$k] = $Sources[$k]
    }
    try {
        ($ordered | ConvertTo-Json) | Set-Content -Path $Script:RefSourcesPath -Encoding UTF8
        Write-Status "Reference data source URLs saved" "Success"
        return $true
    } catch {
        Write-Status ("Failed to save reference_sources.json: " + $_.Exception.Message) "Error"
        return $false
    }
}

# ============================================================
# GUI - DATA MANAGEMENT TAB
# ============================================================

function Add-DataManagementTab {
    param($TabPage)
    $TabPage.AutoScroll = $true
    $g = New-Object System.Windows.Forms.GroupBox
    $g.Text = "Backups"
    $g.Location = New-Object System.Drawing.Point(10, 10)
    $g.Size = New-Object System.Drawing.Size(420, 400)
    $g.ForeColor = $Script:GoldColor
    
    $Script:BackupListBox = New-Object System.Windows.Forms.ListBox
    $Script:BackupListBox.Location = New-Object System.Drawing.Point(10, 30)
    $Script:BackupListBox.Size = New-Object System.Drawing.Size(400, 250)
    $Script:BackupListBox.BackColor = [System.Drawing.Color]::FromArgb(20, 20, 40)
    $Script:BackupListBox.ForeColor = $Script:TxtColor
    $Script:BackupListBox.Font = New-Object System.Drawing.Font("Consolas", 9)
    $g.Controls.Add($Script:BackupListBox)
    
    $btnBackup = New-Object System.Windows.Forms.Button
    $btnBackup.Text = "Create Backup"
    $btnBackup.Location = New-Object System.Drawing.Point(10, 295)
    $btnBackup.Size = New-Object System.Drawing.Size(190, 35)
    $btnBackup.BackColor = $Script:GreenColor
    $btnBackup.ForeColor = [System.Drawing.Color]::White
    $btnBackup.FlatStyle = "Flat"
    $btnBackup.Add_Click({
        $n = New-Backup
        Update-BackupList
        Show-InfoDialog -Message ("Backup created: " + $n)
    })
    $g.Controls.Add($btnBackup)
    
    $btnRestore = New-Object System.Windows.Forms.Button
    $btnRestore.Text = "Restore Selected"
    $btnRestore.Location = New-Object System.Drawing.Point(210, 295)
    $btnRestore.Size = New-Object System.Drawing.Size(200, 35)
    $btnRestore.BackColor = $Script:GoldColor
    $btnRestore.ForeColor = [System.Drawing.Color]::Black
    $btnRestore.FlatStyle = "Flat"
    $btnRestore.Add_Click({
        $sel = $Script:BackupListBox.SelectedItem
        if (-not $sel) {
            Show-ErrorDialog -Message "Select a backup"
            return
        }
        if (Show-ConfirmDialog -Message ("Restore " + $sel + "?")) {
            Restore-Backup -BackupName $sel | Out-Null
            Update-BackupList
        }
    })
    $g.Controls.Add($btnRestore)
    
    $btnDelBk = New-Object System.Windows.Forms.Button
    $btnDelBk.Text = "Delete Selected"
    $btnDelBk.Location = New-Object System.Drawing.Point(10, 340)
    $btnDelBk.Size = New-Object System.Drawing.Size(190, 30)
    $btnDelBk.BackColor = $Script:RedColor
    $btnDelBk.ForeColor = [System.Drawing.Color]::White
    $btnDelBk.FlatStyle = "Flat"
    $btnDelBk.Add_Click({
        $sel = $Script:BackupListBox.SelectedItem
        if (-not $sel) {
            Show-ErrorDialog -Message "Select a backup"
            return
        }
        if (Show-ConfirmDialog -Message ("Delete " + $sel + "?")) {
            Remove-Backup -BackupName $sel | Out-Null
            Update-BackupList
        }
    })
    $g.Controls.Add($btnDelBk)
    
    $btnRefBk = New-Object System.Windows.Forms.Button
    $btnRefBk.Text = "Refresh"
    $btnRefBk.Location = New-Object System.Drawing.Point(210, 340)
    $btnRefBk.Size = New-Object System.Drawing.Size(200, 30)
    $btnRefBk.BackColor = $Script:BgMedium
    $btnRefBk.ForeColor = $Script:GoldColor
    $btnRefBk.FlatStyle = "Flat"
    $btnRefBk.Add_Click({ Update-BackupList })
    $g.Controls.Add($btnRefBk)
    
    $TabPage.Controls.Add($g)
    
    $g2 = New-Object System.Windows.Forms.GroupBox
    $g2.Text = "Data Info"
    $g2.Location = New-Object System.Drawing.Point(440, 10)
    $g2.Size = New-Object System.Drawing.Size(410, 400)
    $g2.ForeColor = $Script:GoldColor
    
    $Script:InfoTextBox = New-Object System.Windows.Forms.TextBox
    $Script:InfoTextBox.Multiline = $true
    $Script:InfoTextBox.ReadOnly = $true
    $Script:InfoTextBox.ScrollBars = "Vertical"
    $Script:InfoTextBox.Location = New-Object System.Drawing.Point(10, 30)
    $Script:InfoTextBox.Size = New-Object System.Drawing.Size(390, 300)
    $Script:InfoTextBox.BackColor = [System.Drawing.Color]::FromArgb(20, 20, 40)
    $Script:InfoTextBox.ForeColor = $Script:ParchColor
    $Script:InfoTextBox.Font = New-Object System.Drawing.Font("Consolas", 9)
    $g2.Controls.Add($Script:InfoTextBox)
    
    $btnClrRolls = New-Object System.Windows.Forms.Button
    $btnClrRolls.Text = "Clear Roll History"
    $btnClrRolls.Location = New-Object System.Drawing.Point(10, 340)
    $btnClrRolls.Size = New-Object System.Drawing.Size(185, 30)
    $btnClrRolls.BackColor = $Script:BgMedium
    $btnClrRolls.ForeColor = $Script:GoldColor
    $btnClrRolls.FlatStyle = "Flat"
    $btnClrRolls.Add_Click({
        if (Show-ConfirmDialog -Message "Clear all rolls?") {
            if (Test-Path $Script:RollsPath) {
                Set-Content -Path $Script:RollsPath -Value "[]" -Encoding UTF8
                Update-InfoBox
            }
        }
    })
    $g2.Controls.Add($btnClrRolls)
    
    $TabPage.Controls.Add($g2)
    
    # ------------------------------------------------------------
    # Reference Data Sources -- editable open5e API URLs used by the
    # "Fetch All Data" / "Refresh All Data" button on the web app's
    # Reference tab, instead of those being hardcoded in index.html.
    # ------------------------------------------------------------
    $g3 = New-Object System.Windows.Forms.GroupBox
    $g3.Text = "Reference Data Sources (open5e API)"
    $g3.Location = New-Object System.Drawing.Point(10, 420)
    $g3.Size = New-Object System.Drawing.Size(840, 330)
    $g3.ForeColor = $Script:GoldColor
    
    $lblRefHelp = New-Object System.Windows.Forms.Label
    $lblRefHelp.Text = "These are the URLs the 'Fetch All Data' button on the web app's Reference tab pulls SRD spells/feats/races/etc. from. Change one if open5e moves/renames an endpoint, or to point it at a mirror. Leave blank to fall back to the default."
    $lblRefHelp.Location = New-Object System.Drawing.Point(15, 25)
    $lblRefHelp.Size = New-Object System.Drawing.Size(805, 32)
    $lblRefHelp.ForeColor = $Script:ParchColor
    $lblRefHelp.Font = New-Object System.Drawing.Font("Segoe UI", 8)
    $g3.Controls.Add($lblRefHelp)
    
    $refLabels = [ordered]@{
        spells      = "Spells:"
        feats       = "Feats:"
        magicitems  = "Magic Items:"
        races       = "Races/Species:"
        backgrounds = "Backgrounds:"
        conditions  = "Conditions:"
        classes     = "Classes:"
    }
    $Script:RefSourceTextBoxes = @{}
    $ry = 62
    foreach ($rkey in $refLabels.Keys) {
        $rl = New-Object System.Windows.Forms.Label
        $rl.Text = $refLabels[$rkey]
        $rl.Location = New-Object System.Drawing.Point(15, $ry)
        $rl.Size = New-Object System.Drawing.Size(105, 25)
        $rl.ForeColor = $Script:ParchColor
        $g3.Controls.Add($rl)
        
        $rt = New-Object System.Windows.Forms.TextBox
        $rt.Location = New-Object System.Drawing.Point(125, ($ry - 2))
        $rt.Size = New-Object System.Drawing.Size(700, 25)
        $rt.BackColor = $Script:BgMedium
        $rt.ForeColor = $Script:TxtColor
        $rt.Font = New-Object System.Drawing.Font("Consolas", 8.5)
        $g3.Controls.Add($rt)
        $Script:RefSourceTextBoxes[$rkey] = $rt
        
        $ry += 30
    }
    
    $btnSaveRef = New-Object System.Windows.Forms.Button
    $btnSaveRef.Text = "Save URLs"
    $btnSaveRef.Location = New-Object System.Drawing.Point(15, ($ry + 8))
    $btnSaveRef.Size = New-Object System.Drawing.Size(150, 30)
    $btnSaveRef.BackColor = $Script:AccentColor
    $btnSaveRef.ForeColor = [System.Drawing.Color]::White
    $btnSaveRef.FlatStyle = "Flat"
    $btnSaveRef.Add_Click({
        $vals = @{}
        foreach ($rkey in $Script:RefSourceTextBoxes.Keys) {
            $v = $Script:RefSourceTextBoxes[$rkey].Text.Trim()
            if (Test-Empty $v) { $v = $Script:RefSourceDefaults[$rkey] }
            $vals[$rkey] = $v
        }
        if (Save-RefSources -Sources $vals) {
            Show-InfoDialog -Message "Saved. The web app picks these up next time it loads reference data (or click 'Refresh All Data' on its Reference tab)."
        }
    })
    $g3.Controls.Add($btnSaveRef)
    
    $btnResetRef = New-Object System.Windows.Forms.Button
    $btnResetRef.Text = "Reset to Defaults"
    $btnResetRef.Location = New-Object System.Drawing.Point(175, ($ry + 8))
    $btnResetRef.Size = New-Object System.Drawing.Size(150, 30)
    $btnResetRef.BackColor = $Script:BgMedium
    $btnResetRef.ForeColor = $Script:GoldColor
    $btnResetRef.FlatStyle = "Flat"
    $btnResetRef.Add_Click({
        foreach ($rkey in $Script:RefSourceTextBoxes.Keys) {
            $Script:RefSourceTextBoxes[$rkey].Text = $Script:RefSourceDefaults[$rkey]
        }
        if (Test-Path $Script:RefSourcesPath) {
            Remove-Item -Path $Script:RefSourcesPath -Force
        }
        Write-Status "Reference data source URLs reset to open5e defaults" "Success"
    })
    $g3.Controls.Add($btnResetRef)
    
    $TabPage.Controls.Add($g3)
    
    # Populate from whatever's saved on disk (or defaults if nothing saved yet)
    $currentRefSources = Get-RefSources
    foreach ($rkey in $Script:RefSourceTextBoxes.Keys) {
        $Script:RefSourceTextBoxes[$rkey].Text = $currentRefSources[$rkey]
    }
}

function Update-BackupList {
    if (-not $Script:BackupListBox) { return }
    $Script:BackupListBox.Items.Clear()
    $backups = Get-BackupList
    foreach ($b in $backups) {
        $Script:BackupListBox.Items.Add($b.Name) | Out-Null
    }
    if ($Script:BackupListBox.Items.Count -eq 0) {
        $Script:BackupListBox.Items.Add("(no backups)") | Out-Null
    }
}

function Update-InfoBox {
    if (-not $Script:InfoTextBox) { return }
    $info = "Data Folder: $Script:DataFolder`r`n`r`n"
    $chars = Get-Characters
    $names = @($chars.Keys | Sort-Object)
    $info += "Characters: $($names.Count)`r`n"
    foreach ($n in $names) { $info += "  - $n`r`n" }
    if (Test-Path $Script:HomebrewPath) {
        $hb = Get-ChildItem -Path $Script:HomebrewPath -Filter "*.json" -File
        $info += "`r`nHomebrew files: $($hb.Count)`r`n"
    }
    $backups = Get-BackupList
    $info += "`r`nBackups: $($backups.Count)`r`n"

    # Full data-file inventory, kept in sync with server.js's data model
    $info += "`r`n--- Data Files (server.js) ---`r`n"
    $summary = Get-DataFileSummary
    foreach ($row in $summary) {
        if ($row.Exists) {
            $countSuffix = if ($null -ne $row.Count) { " ($($row.Count) files)" } else { "" }
            $info += "  [OK]      $($row.Label): $($row.SizeKb) KB$countSuffix`r`n"
        } else {
            $info += "  [MISSING] $($row.Label)`r`n"
        }
    }
    $missingCount = ($summary | Where-Object { -not $_.Exists }).Count
    if ($missingCount -gt 0) {
        $info += "`r`n$missingCount file(s) not yet created -- they will be created automatically by server.js the first time it runs or that feature is used.`r`n"
    }

    $Script:InfoTextBox.Text = $info
}

# ============================================================
# GUI - CAMPAIGN TAB
# ============================================================

function Add-CampaignTab {
    param($TabPage)
    $g = New-Object System.Windows.Forms.GroupBox
    $g.Text = "Campaign Header"
    $g.Location = New-Object System.Drawing.Point(10, 10)
    $g.Size = New-Object System.Drawing.Size(840, 250)
    $g.ForeColor = $Script:GoldColor
    
    $l1 = New-Object System.Windows.Forms.Label
    $l1.Text = "Title:"
    $l1.Location = New-Object System.Drawing.Point(15, 35)
    $l1.Size = New-Object System.Drawing.Size(100, 25)
    $l1.ForeColor = $Script:ParchColor
    $g.Controls.Add($l1)
    
    $Script:TxtCampaignTitle = New-Object System.Windows.Forms.TextBox
    $Script:TxtCampaignTitle.Location = New-Object System.Drawing.Point(130, 32)
    $Script:TxtCampaignTitle.Size = New-Object System.Drawing.Size(680, 25)
    $Script:TxtCampaignTitle.BackColor = [System.Drawing.Color]::FromArgb(20, 20, 40)
    $Script:TxtCampaignTitle.ForeColor = $Script:GoldColor
    $Script:TxtCampaignTitle.Font = New-Object System.Drawing.Font("Segoe UI", 10)
    $g.Controls.Add($Script:TxtCampaignTitle)
    
    $l2 = New-Object System.Windows.Forms.Label
    $l2.Text = "Subtitle:"
    $l2.Location = New-Object System.Drawing.Point(15, 75)
    $l2.Size = New-Object System.Drawing.Size(100, 25)
    $l2.ForeColor = $Script:ParchColor
    $g.Controls.Add($l2)
    
    $Script:TxtCampaignSubtitle = New-Object System.Windows.Forms.TextBox
    $Script:TxtCampaignSubtitle.Location = New-Object System.Drawing.Point(130, 72)
    $Script:TxtCampaignSubtitle.Size = New-Object System.Drawing.Size(680, 25)
    $Script:TxtCampaignSubtitle.BackColor = [System.Drawing.Color]::FromArgb(20, 20, 40)
    $Script:TxtCampaignSubtitle.ForeColor = $Script:ParchColor
    $Script:TxtCampaignSubtitle.Font = New-Object System.Drawing.Font("Segoe UI", 10)
    $g.Controls.Add($Script:TxtCampaignSubtitle)
    
    $l3 = New-Object System.Windows.Forms.Label
    $l3.Text = "Loading Title:"
    $l3.Location = New-Object System.Drawing.Point(15, 115)
    $l3.Size = New-Object System.Drawing.Size(110, 25)
    $l3.ForeColor = $Script:ParchColor
    $g.Controls.Add($l3)
    
    $Script:TxtLoadingTitle = New-Object System.Windows.Forms.TextBox
    $Script:TxtLoadingTitle.Location = New-Object System.Drawing.Point(130, 112)
    $Script:TxtLoadingTitle.Size = New-Object System.Drawing.Size(680, 25)
    $Script:TxtLoadingTitle.BackColor = [System.Drawing.Color]::FromArgb(20, 20, 40)
    $Script:TxtLoadingTitle.ForeColor = $Script:GoldColor
    $Script:TxtLoadingTitle.Font = New-Object System.Drawing.Font("Segoe UI", 10)
    $g.Controls.Add($Script:TxtLoadingTitle)
    
    $l4 = New-Object System.Windows.Forms.Label
    $l4.Text = "Loading Subtitle:"
    $l4.Location = New-Object System.Drawing.Point(15, 155)
    $l4.Size = New-Object System.Drawing.Size(110, 25)
    $l4.ForeColor = $Script:ParchColor
    $g.Controls.Add($l4)
    
    $Script:TxtLoadingSubtitle = New-Object System.Windows.Forms.TextBox
    $Script:TxtLoadingSubtitle.Location = New-Object System.Drawing.Point(130, 152)
    $Script:TxtLoadingSubtitle.Size = New-Object System.Drawing.Size(680, 25)
    $Script:TxtLoadingSubtitle.BackColor = [System.Drawing.Color]::FromArgb(20, 20, 40)
    $Script:TxtLoadingSubtitle.ForeColor = $Script:ParchColor
    $Script:TxtLoadingSubtitle.Font = New-Object System.Drawing.Font("Segoe UI", 10)
    $g.Controls.Add($Script:TxtLoadingSubtitle)
    
    $btnSave = New-Object System.Windows.Forms.Button
    $btnSave.Text = "Save Header"
    $btnSave.Location = New-Object System.Drawing.Point(130, 200)
    $btnSave.Size = New-Object System.Drawing.Size(150, 35)
    $btnSave.BackColor = $Script:GreenColor
    $btnSave.ForeColor = [System.Drawing.Color]::White
    $btnSave.FlatStyle = "Flat"
    $btnSave.Add_Click({
        $t = $Script:TxtCampaignTitle.Text.Trim()
        $s = $Script:TxtCampaignSubtitle.Text.Trim()
        $lt = $Script:TxtLoadingTitle.Text.Trim()
        $ls = $Script:TxtLoadingSubtitle.Text.Trim()
        if (Test-Empty $t) {
            Show-ErrorDialog -Message "Title cannot be empty"
            return
        }
        New-Backup -Reason "PreHeader" | Out-Null
        if (Set-CampaignHeader -Title $t -Subtitle $s -LoadingTitle $lt -LoadingSubtitle $ls) {
            Show-InfoDialog -Message "Saved"
            Update-BackupList
        }
    })
    $g.Controls.Add($btnSave)
    
    $btnReload = New-Object System.Windows.Forms.Button
    $btnReload.Text = "Reload"
    $btnReload.Location = New-Object System.Drawing.Point(290, 200)
    $btnReload.Size = New-Object System.Drawing.Size(150, 35)
    $btnReload.BackColor = $Script:BgMedium
    $btnReload.ForeColor = $Script:GoldColor
    $btnReload.FlatStyle = "Flat"
    $btnReload.Add_Click({ Update-CampaignHeader })
    $g.Controls.Add($btnReload)
    
    $btnNewCampaign = New-Object System.Windows.Forms.Button
    $btnNewCampaign.Text = "New Campaign..."
    $btnNewCampaign.Location = New-Object System.Drawing.Point(460, 200)
    $btnNewCampaign.Size = New-Object System.Drawing.Size(220, 35)
    $btnNewCampaign.BackColor = $Script:AccentColor
    $btnNewCampaign.ForeColor = [System.Drawing.Color]::White
    $btnNewCampaign.FlatStyle = "Flat"
    $btnNewCampaign.Add_Click({ Show-NewCampaignDialog })
    $g.Controls.Add($btnNewCampaign)
    
    $TabPage.Controls.Add($g)
    
    $g2 = New-Object System.Windows.Forms.GroupBox
    $g2.Text = "Overview"
    $g2.Location = New-Object System.Drawing.Point(10, 270)
    $g2.Size = New-Object System.Drawing.Size(840, 140)
    $g2.ForeColor = $Script:GoldColor
    
    $Script:CampaignStatsBox = New-Object System.Windows.Forms.TextBox
    $Script:CampaignStatsBox.Multiline = $true
    $Script:CampaignStatsBox.ReadOnly = $true
    $Script:CampaignStatsBox.ScrollBars = "Vertical"
    $Script:CampaignStatsBox.Location = New-Object System.Drawing.Point(10, 30)
    $Script:CampaignStatsBox.Size = New-Object System.Drawing.Size(820, 100)
    $Script:CampaignStatsBox.BackColor = [System.Drawing.Color]::FromArgb(20, 20, 40)
    $Script:CampaignStatsBox.ForeColor = $Script:ParchColor
    $Script:CampaignStatsBox.Font = New-Object System.Drawing.Font("Consolas", 9)
    $g2.Controls.Add($Script:CampaignStatsBox)
    
    $TabPage.Controls.Add($g2)
}

function Update-CampaignHeader {
    if (-not $Script:TxtCampaignTitle) { return }
    $h = Get-CampaignHeader
    $Script:TxtCampaignTitle.Text = $h.Title
    $Script:TxtCampaignSubtitle.Text = $h.Subtitle
    if ($Script:TxtLoadingTitle) { $Script:TxtLoadingTitle.Text = $h.LoadingTitle }
    if ($Script:TxtLoadingSubtitle) { $Script:TxtLoadingSubtitle.Text = $h.LoadingSubtitle }
    Update-CampaignStats
}

function Update-CampaignStats {
    if (-not $Script:CampaignStatsBox) { return }
    $s = ""
    $h = Get-CampaignHeader
    $s += "Title: $($h.Title)`r`n"
    $s += "Subtitle: $($h.Subtitle)`r`n`r`n"
    $chars = Get-Characters
    $s += "Characters: $($chars.Keys.Count)`r`n`r`n"
    $s += "Data Folder: $Script:DataFolder"
    $Script:CampaignStatsBox.Text = $s
}

# ============================================================
# GUI - CHARACTERS TAB
# ============================================================

function Add-CharactersTab {
    param($TabPage)
    $g = New-Object System.Windows.Forms.GroupBox
    $g.Text = "Characters"
    $g.Location = New-Object System.Drawing.Point(10, 10)
    $g.Size = New-Object System.Drawing.Size(280, 400)
    $g.ForeColor = $Script:GoldColor
    
    $Script:CharListBox = New-Object System.Windows.Forms.ListBox
    $Script:CharListBox.Location = New-Object System.Drawing.Point(10, 30)
    $Script:CharListBox.Size = New-Object System.Drawing.Size(260, 280)
    $Script:CharListBox.BackColor = [System.Drawing.Color]::FromArgb(20, 20, 40)
    $Script:CharListBox.ForeColor = $Script:TxtColor
    $Script:CharListBox.Font = New-Object System.Drawing.Font("Segoe UI", 10)
    $Script:CharListBox.Add_SelectedIndexChanged({ Load-SelectedCharacter })
    $g.Controls.Add($Script:CharListBox)
    
    $b1 = New-Object System.Windows.Forms.Button
    $b1.Text = "Refresh"
    $b1.Location = New-Object System.Drawing.Point(10, 320)
    $b1.Size = New-Object System.Drawing.Size(80, 30)
    $b1.BackColor = $Script:BgMedium
    $b1.ForeColor = $Script:GoldColor
    $b1.FlatStyle = "Flat"
    $b1.Add_Click({ Update-CharacterList })
    $g.Controls.Add($b1)
    
    $b2 = New-Object System.Windows.Forms.Button
    $b2.Text = "+ New"
    $b2.Location = New-Object System.Drawing.Point(100, 320)
    $b2.Size = New-Object System.Drawing.Size(170, 30)
    $b2.BackColor = $Script:GreenColor
    $b2.ForeColor = [System.Drawing.Color]::White
    $b2.FlatStyle = "Flat"
    $b2.Add_Click({ Show-NewCharacterDialog })
    $g.Controls.Add($b2)
    
    $b3 = New-Object System.Windows.Forms.Button
    $b3.Text = "Delete Selected"
    $b3.Location = New-Object System.Drawing.Point(10, 360)
    $b3.Size = New-Object System.Drawing.Size(260, 30)
    $b3.BackColor = $Script:RedColor
    $b3.ForeColor = [System.Drawing.Color]::White
    $b3.FlatStyle = "Flat"
    $b3.Add_Click({ Remove-SelectedCharacter })
    $g.Controls.Add($b3)
    
    $TabPage.Controls.Add($g)
    
    $g2 = New-Object System.Windows.Forms.GroupBox
    $g2.Text = "Edit Character"
    $g2.Location = New-Object System.Drawing.Point(300, 10)
    $g2.Size = New-Object System.Drawing.Size(550, 400)
    $g2.ForeColor = $Script:GoldColor
    
    Add-EditField -Parent $g2 -Label "Name:" -Y 35 -Var "CharName"
    Add-EditField -Parent $g2 -Label "Race:" -Y 75 -Var "CharRace"
    Add-EditField -Parent $g2 -Label "Class:" -Y 115 -Var "CharClass"
    Add-EditField -Parent $g2 -Label "Level:" -Y 155 -Var "CharLevel" -IsNumeric $true
    
    $Script:ChkSpellcaster = New-Object System.Windows.Forms.CheckBox
    $Script:ChkSpellcaster.Text = "Spellcaster"
    $Script:ChkSpellcaster.Location = New-Object System.Drawing.Point(130, 195)
    $Script:ChkSpellcaster.Size = New-Object System.Drawing.Size(200, 25)
    $Script:ChkSpellcaster.ForeColor = $Script:ParchColor
    $g2.Controls.Add($Script:ChkSpellcaster)
    
    Add-EditField -Parent $g2 -Label "Max HP:" -Y 235 -Var "CharMaxHp" -IsNumeric $true
    Add-EditField -Parent $g2 -Label "AC:" -Y 275 -Var "CharAc" -IsNumeric $true
    
    $bSave = New-Object System.Windows.Forms.Button
    $bSave.Text = "Save Character"
    $bSave.Location = New-Object System.Drawing.Point(130, 325)
    $bSave.Size = New-Object System.Drawing.Size(180, 40)
    $bSave.BackColor = $Script:GreenColor
    $bSave.ForeColor = [System.Drawing.Color]::White
    $bSave.FlatStyle = "Flat"
    $bSave.Add_Click({ Save-EditedCharacter })
    $g2.Controls.Add($bSave)
    
    $TabPage.Controls.Add($g2)
}

function Add-EditField {
    param($Parent, $Label, $Y, $Var, [bool]$IsNumeric = $false)
    $l = New-Object System.Windows.Forms.Label
    $l.Text = $Label
    $l.Location = New-Object System.Drawing.Point(15, ($Y + 3))
    $l.Size = New-Object System.Drawing.Size(110, 20)
    $l.ForeColor = $Script:ParchColor
    $Parent.Controls.Add($l)
    if ($IsNumeric) {
        $c = New-Object System.Windows.Forms.NumericUpDown
        $c.Minimum = 0
        $c.Maximum = 999
        $c.Size = New-Object System.Drawing.Size(120, 25)
    } else {
        $c = New-Object System.Windows.Forms.TextBox
        $c.Size = New-Object System.Drawing.Size(380, 25)
    }
    $c.Location = New-Object System.Drawing.Point(130, $Y)
    $c.BackColor = [System.Drawing.Color]::FromArgb(20, 20, 40)
    $c.ForeColor = $Script:TxtColor
    $c.Font = New-Object System.Drawing.Font("Segoe UI", 10)
    $Parent.Controls.Add($c)
    Set-Variable -Name ("Txt" + $Var) -Value $c -Scope Script
}

function Update-CharacterList {
    if (-not $Script:CharListBox) { return }
    $Script:CharListBox.Items.Clear()
    $chars = Get-Characters
    foreach ($n in ($chars.Keys | Sort-Object)) {
        $Script:CharListBox.Items.Add($n) | Out-Null
    }
    if ($Script:CharListBox.Items.Count -eq 0) {
        $Script:CharListBox.Items.Add("(no characters)") | Out-Null
    }
}

function Load-SelectedCharacter {
    if (-not $Script:CharListBox) { return }
    $sel = $Script:CharListBox.SelectedItem
    if (-not $sel -or $sel -eq "(no characters)") { return }
    $chars = Get-Characters
    if (-not $chars.ContainsKey($sel)) { return }
    $ch = $chars[$sel]
    $sh = $ch.sheet
    $Script:TxtCharName.Text = $sel
    if ($sh) {
        $Script:TxtCharRace.Text = if ($sh.race) { $sh.race } else { "" }
        $fc = $null
        if ($sh.classes -and $sh.classes.Count -gt 0) { $fc = $sh.classes[0] }
        $Script:TxtCharClass.Text = if ($fc -and $fc.name) { $fc.name } else { "" }
        $Script:TxtCharLevel.Value = if ($fc -and $fc.level) { [int]$fc.level } else { 1 }
        $Script:ChkSpellcaster.Checked = if ($fc -and $fc.isCaster) { [bool]$fc.isCaster } else { $false }
        $Script:TxtCharMaxHp.Value = if ($sh.maxHp) { [int]$sh.maxHp } else { 10 }
        $Script:TxtCharAc.Value = if ($sh.ac) { [int]$sh.ac } else { 10 }
    }
}

function Save-EditedCharacter {
    if (-not $Script:TxtCharName) { return }
    $newName = $Script:TxtCharName.Text.Trim()
    $orig = $Script:CharListBox.SelectedItem
    if (Test-Empty $newName) {
        Show-ErrorDialog -Message "Name required"
        return
    }
    if (-not $orig -or $orig -eq "(no characters)") {
        Show-ErrorDialog -Message "Select a character first"
        return
    }
    New-Backup -Reason "PreCharEdit" | Out-Null
    $chars = Get-Characters
    $ex = $chars[$orig]
    if (-not $ex) { return }
    if ($newName -ne $orig) {
        if ($chars.ContainsKey($newName)) {
            Show-ErrorDialog -Message "Name taken"
            return
        }
        $chars.Remove($orig)
    }
    if (-not $ex.sheet) {
        $ex.sheet = (New-DefaultCharacterSheet -Name $newName).sheet
    }
    $ex.sheet.race = $Script:TxtCharRace.Text.Trim()
    $ex.sheet.maxHp = [int]$Script:TxtCharMaxHp.Value
    $ex.sheet.hp = [int]$Script:TxtCharMaxHp.Value
    $ex.sheet.ac = [int]$Script:TxtCharAc.Value
    if (-not $ex.sheet.classes -or $ex.sheet.classes.Count -eq 0) {
        $ex.sheet.classes = @(@{
            name = $Script:TxtCharClass.Text.Trim()
            subclass = ""
            level = [int]$Script:TxtCharLevel.Value
            isCaster = [bool]$Script:ChkSpellcaster.Checked
        })
    } else {
        $ex.sheet.classes[0].name = $Script:TxtCharClass.Text.Trim()
        $ex.sheet.classes[0].level = [int]$Script:TxtCharLevel.Value
        $ex.sheet.classes[0].isCaster = [bool]$Script:ChkSpellcaster.Checked
    }
    $chars[$newName] = $ex
    Save-Characters -Characters $chars
    Update-CharacterList
    Update-BackupList
    Update-InfoBox
    Show-InfoDialog -Message ("Saved: " + $newName)
}

function Show-NewCharacterDialog {
    $d = New-Object System.Windows.Forms.Form
    $d.Text = "New Character"
    $d.Size = New-Object System.Drawing.Size(400, 380)
    $d.StartPosition = "CenterParent"
    $d.BackColor = $Script:BgDark
    $d.ForeColor = $Script:TxtColor
    $d.FormBorderStyle = "FixedDialog"
    $d.MaximizeBox = $false
    $d.MinimizeBox = $false
    
    $y = 20
    $fields = @{}
    foreach ($f in @(@("Name", $false), @("Race", $false), @("Class", $false), @("Level", $true))) {
        $lbl = New-Object System.Windows.Forms.Label
        $lbl.Text = ($f[0] + ":")
        $lbl.Location = New-Object System.Drawing.Point(20, ($y + 3))
        $lbl.Size = New-Object System.Drawing.Size(100, 20)
        $lbl.ForeColor = $Script:GoldColor
        $d.Controls.Add($lbl)
        if ($f[1]) {
            $c = New-Object System.Windows.Forms.NumericUpDown
            $c.Minimum = 1
            $c.Maximum = 20
            $c.Value = 1
        } else {
            $c = New-Object System.Windows.Forms.TextBox
        }
        $c.Location = New-Object System.Drawing.Point(130, $y)
        $c.Size = New-Object System.Drawing.Size(230, 25)
        $c.BackColor = [System.Drawing.Color]::FromArgb(20, 20, 40)
        $c.ForeColor = $Script:TxtColor
        $d.Controls.Add($c)
        $fields[$f[0]] = $c
        $y += 40
    }
    
    $chk = New-Object System.Windows.Forms.CheckBox
    $chk.Text = "Spellcaster"
    $chk.Location = New-Object System.Drawing.Point(130, $y)
    $chk.Size = New-Object System.Drawing.Size(200, 25)
    $chk.ForeColor = $Script:ParchColor
    $d.Controls.Add($chk)
    
    $bC = New-Object System.Windows.Forms.Button
    $bC.Text = "Create"
    $bC.Location = New-Object System.Drawing.Point(130, 260)
    $bC.Size = New-Object System.Drawing.Size(110, 35)
    $bC.BackColor = $Script:GreenColor
    $bC.ForeColor = [System.Drawing.Color]::White
    $bC.FlatStyle = "Flat"
    $bC.Add_Click({
        $n = $fields["Name"].Text.Trim()
        if (Test-Empty $n) {
            Show-ErrorDialog -Message "Name required"
            return
        }
        $chars = Get-Characters
        if ($chars.ContainsKey($n)) {
            Show-ErrorDialog -Message "Name taken"
            return
        }
        New-Backup -Reason "PreCharAdd" | Out-Null
        $newC = New-DefaultCharacterSheet -Name $n -Race $fields["Race"].Text.Trim() -ClassName $fields["Class"].Text.Trim() -Level ([int]$fields["Level"].Value) -IsSpellcaster ([bool]$chk.Checked)
        $chars[$n] = $newC
        Save-Characters -Characters $chars
        Update-CharacterList
        Update-BackupList
        Update-InfoBox
        Update-CampaignStats
        $d.Close()
    })
    $d.Controls.Add($bC)
    
    $bX = New-Object System.Windows.Forms.Button
    $bX.Text = "Cancel"
    $bX.Location = New-Object System.Drawing.Point(250, 260)
    $bX.Size = New-Object System.Drawing.Size(110, 35)
    $bX.BackColor = $Script:BgMedium
    $bX.ForeColor = $Script:GoldColor
    $bX.FlatStyle = "Flat"
    $bX.Add_Click({ $d.Close() })
    $d.Controls.Add($bX)
    
    $d.ShowDialog() | Out-Null
}

function Remove-SelectedCharacter {
    $sel = $Script:CharListBox.SelectedItem
    if (-not $sel -or $sel -eq "(no characters)") {
        Show-ErrorDialog -Message "Select a character"
        return
    }
    if (Show-ConfirmDialog -Message ("Delete " + $sel + "?")) {
        New-Backup -Reason "PreCharDelete" | Out-Null
        $chars = Get-Characters
        $chars.Remove($sel)
        Save-Characters -Characters $chars
        Update-CharacterList
        Update-BackupList
        Update-InfoBox
        $Script:TxtCharName.Text = ""
        $Script:TxtCharRace.Text = ""
        $Script:TxtCharClass.Text = ""
        $Script:TxtCharLevel.Value = 1
        $Script:TxtCharMaxHp.Value = 10
        $Script:TxtCharAc.Value = 10
        $Script:ChkSpellcaster.Checked = $false
    }
}

# ============================================================
# GUI - SERVER TAB
# ============================================================

function Add-ServerTab {
    param($TabPage)
    $TabPage.AutoScroll = $true
    
    $gd = New-Object System.Windows.Forms.GroupBox
    $gd.Text = "Dependencies"
    $gd.Location = New-Object System.Drawing.Point(10, 10)
    $gd.Size = New-Object System.Drawing.Size(840, 130)
    $gd.ForeColor = $Script:GoldColor
    
    $ln = New-Object System.Windows.Forms.Label
    $ln.Text = "Node.js:"
    $ln.Location = New-Object System.Drawing.Point(15, 30)
    $ln.Size = New-Object System.Drawing.Size(80, 25)
    $ln.ForeColor = $Script:ParchColor
    $gd.Controls.Add($ln)
    
    $Script:LblNodeStatus = New-Object System.Windows.Forms.Label
    $Script:LblNodeStatus.Text = "Checking..."
    $Script:LblNodeStatus.Location = New-Object System.Drawing.Point(100, 30)
    $Script:LblNodeStatus.Size = New-Object System.Drawing.Size(400, 25)
    $Script:LblNodeStatus.ForeColor = $Script:GoldColor
    $Script:LblNodeStatus.Font = New-Object System.Drawing.Font("Consolas", 9)
    $gd.Controls.Add($Script:LblNodeStatus)
    
    $bn = New-Object System.Windows.Forms.Button
    $bn.Text = "Get Node.js"
    $bn.Location = New-Object System.Drawing.Point(650, 27)
    $bn.Size = New-Object System.Drawing.Size(180, 30)
    $bn.BackColor = $Script:BgMedium
    $bn.ForeColor = $Script:GoldColor
    $bn.FlatStyle = "Flat"
    $bn.Add_Click({ Start-Process "https://nodejs.org/en/download/" })
    $gd.Controls.Add($bn)
    
    $lc = New-Object System.Windows.Forms.Label
    $lc.Text = "Cloudflared:"
    $lc.Location = New-Object System.Drawing.Point(15, 70)
    $lc.Size = New-Object System.Drawing.Size(80, 25)
    $lc.ForeColor = $Script:ParchColor
    $gd.Controls.Add($lc)
    
    $Script:LblCfStatus = New-Object System.Windows.Forms.Label
    $Script:LblCfStatus.Text = "Checking..."
    $Script:LblCfStatus.Location = New-Object System.Drawing.Point(100, 70)
    $Script:LblCfStatus.Size = New-Object System.Drawing.Size(400, 25)
    $Script:LblCfStatus.ForeColor = $Script:GoldColor
    $Script:LblCfStatus.Font = New-Object System.Drawing.Font("Consolas", 9)
    $gd.Controls.Add($Script:LblCfStatus)
    
    $bc = New-Object System.Windows.Forms.Button
    $bc.Text = "Install Cloudflared"
    $bc.Location = New-Object System.Drawing.Point(650, 67)
    $bc.Size = New-Object System.Drawing.Size(180, 30)
    $bc.BackColor = $Script:BgMedium
    $bc.ForeColor = $Script:GoldColor
    $bc.FlatStyle = "Flat"
    $bc.Add_Click({
        if (Install-Cloudflared) {
            Update-ServerStatus
        }
    })
    $gd.Controls.Add($bc)
    
    $TabPage.Controls.Add($gd)
    
    $gs = New-Object System.Windows.Forms.GroupBox
    $gs.Text = "Server Control"
    $gs.Location = New-Object System.Drawing.Point(10, 150)
    $gs.Size = New-Object System.Drawing.Size(840, 260)
    $gs.ForeColor = $Script:GoldColor
    
    $ls = New-Object System.Windows.Forms.Label
    $ls.Text = "Status:"
    $ls.Location = New-Object System.Drawing.Point(15, 35)
    $ls.Size = New-Object System.Drawing.Size(80, 25)
    $ls.ForeColor = $Script:ParchColor
    $gs.Controls.Add($ls)
    
    $Script:LblServerStatus = New-Object System.Windows.Forms.Label
    $Script:LblServerStatus.Text = "Stopped"
    $Script:LblServerStatus.Location = New-Object System.Drawing.Point(100, 35)
    $Script:LblServerStatus.Size = New-Object System.Drawing.Size(700, 25)
    $Script:LblServerStatus.ForeColor = $Script:RedColor
    $Script:LblServerStatus.Font = New-Object System.Drawing.Font("Segoe UI", 11, [System.Drawing.FontStyle]::Bold)
    $gs.Controls.Add($Script:LblServerStatus)
    
    $llu = New-Object System.Windows.Forms.Label
    $llu.Text = "Local URL:"
    $llu.Location = New-Object System.Drawing.Point(15, 75)
    $llu.Size = New-Object System.Drawing.Size(80, 25)
    $llu.ForeColor = $Script:ParchColor
    $gs.Controls.Add($llu)
    
    $Script:LblLocalUrl = New-Object System.Windows.Forms.Label
    $Script:LblLocalUrl.Text = "(not running)"
    $Script:LblLocalUrl.Location = New-Object System.Drawing.Point(100, 75)
    $Script:LblLocalUrl.Size = New-Object System.Drawing.Size(500, 25)
    $Script:LblLocalUrl.ForeColor = $Script:GoldColor
    $Script:LblLocalUrl.Font = New-Object System.Drawing.Font("Consolas", 10)
    $gs.Controls.Add($Script:LblLocalUrl)
    
    $bcl = New-Object System.Windows.Forms.Button
    $bcl.Text = "Copy"
    $bcl.Location = New-Object System.Drawing.Point(610, 72)
    $bcl.Size = New-Object System.Drawing.Size(80, 28)
    $bcl.BackColor = $Script:BgMedium
    $bcl.ForeColor = $Script:GoldColor
    $bcl.FlatStyle = "Flat"
    $bcl.Add_Click({
        if ($Script:ServerProcess -and -not $Script:ServerProcess.HasExited) {
            Set-Clipboard -Value "http://localhost:3000"
        }
    })
    $gs.Controls.Add($bcl)
    
    $lpu = New-Object System.Windows.Forms.Label
    $lpu.Text = "Public URL:"
    $lpu.Location = New-Object System.Drawing.Point(15, 110)
    $lpu.Size = New-Object System.Drawing.Size(80, 25)
    $lpu.ForeColor = $Script:ParchColor
    $gs.Controls.Add($lpu)
    
    $Script:LblPubUrl = New-Object System.Windows.Forms.Label
    $Script:LblPubUrl.Text = "(no tunnel)"
    $Script:LblPubUrl.Location = New-Object System.Drawing.Point(100, 110)
    $Script:LblPubUrl.Size = New-Object System.Drawing.Size(500, 25)
    $Script:LblPubUrl.ForeColor = $Script:GoldColor
    $Script:LblPubUrl.Font = New-Object System.Drawing.Font("Consolas", 10)
    $gs.Controls.Add($Script:LblPubUrl)
    
    $bcp = New-Object System.Windows.Forms.Button
    $bcp.Text = "Copy"
    $bcp.Location = New-Object System.Drawing.Point(610, 107)
    $bcp.Size = New-Object System.Drawing.Size(80, 28)
    $bcp.BackColor = $Script:BgMedium
    $bcp.ForeColor = $Script:GoldColor
    $bcp.FlatStyle = "Flat"
    $bcp.Add_Click({
        if ($Script:TunnelUrl) {
            Set-Clipboard -Value $Script:TunnelUrl
        }
    })
    $gs.Controls.Add($bcp)
    
    $bsl = New-Object System.Windows.Forms.Button
    $bsl.Text = "Start Server (Local)"
    $bsl.Location = New-Object System.Drawing.Point(15, 165)
    $bsl.Size = New-Object System.Drawing.Size(260, 50)
    $bsl.BackColor = $Script:GreenColor
    $bsl.ForeColor = [System.Drawing.Color]::White
    $bsl.FlatStyle = "Flat"
    $bsl.Font = New-Object System.Drawing.Font("Segoe UI", 10, [System.Drawing.FontStyle]::Bold)
    $bsl.Add_Click({ Start-CampaignServer -WithTunnel $false })
    $gs.Controls.Add($bsl)
    
    $Script:BtnStartPublic = New-Object System.Windows.Forms.Button
    $Script:BtnStartPublic.Text = "Start Server + Public"
    $Script:BtnStartPublic.Location = New-Object System.Drawing.Point(285, 165)
    $Script:BtnStartPublic.Size = New-Object System.Drawing.Size(260, 50)
    $Script:BtnStartPublic.BackColor = $Script:GoldColor
    $Script:BtnStartPublic.ForeColor = [System.Drawing.Color]::Black
    $Script:BtnStartPublic.FlatStyle = "Flat"
    $Script:BtnStartPublic.Font = New-Object System.Drawing.Font("Segoe UI", 10, [System.Drawing.FontStyle]::Bold)
    $Script:BtnStartPublic.Add_Click({ Start-CampaignServer -WithTunnel $true })
    $gs.Controls.Add($Script:BtnStartPublic)
    
    $bst = New-Object System.Windows.Forms.Button
    $bst.Text = "Stop Server"
    $bst.Location = New-Object System.Drawing.Point(555, 165)
    $bst.Size = New-Object System.Drawing.Size(260, 50)
    $bst.BackColor = $Script:RedColor
    $bst.ForeColor = [System.Drawing.Color]::White
    $bst.FlatStyle = "Flat"
    $bst.Font = New-Object System.Drawing.Font("Segoe UI", 10, [System.Drawing.FontStyle]::Bold)
    $bst.Add_Click({ Stop-CampaignServer })
    $gs.Controls.Add($bst)
    
    $bob = New-Object System.Windows.Forms.Button
    $bob.Text = "Open in Browser"
    $bob.Location = New-Object System.Drawing.Point(15, 225)
    $bob.Size = New-Object System.Drawing.Size(260, 30)
    $bob.BackColor = $Script:AccentColor
    $bob.ForeColor = [System.Drawing.Color]::White
    $bob.FlatStyle = "Flat"
    $bob.Add_Click({
        if ($Script:ServerProcess -and -not $Script:ServerProcess.HasExited) {
            Start-Process "http://localhost:3000"
        } else {
            Show-ErrorDialog -Message "Server isn't running. Start it first."
        }
    })
    $gs.Controls.Add($bob)
    
    $TabPage.Controls.Add($gs)
    
    # ------------------------------------------------------------
    # Tunnel Settings -- choose between the ephemeral Quick Tunnel
    # (default) and a pre-configured Dedicated Tunnel. When Dedicated
    # is selected, "Start Server + Public" runs the named tunnel
    # instead of ever touching the quick trycloudflare.com path.
    # ------------------------------------------------------------
    $gt = New-Object System.Windows.Forms.GroupBox
    $gt.Text = "Tunnel Settings"
    $gt.Location = New-Object System.Drawing.Point(10, 420)
    $gt.Size = New-Object System.Drawing.Size(840, 200)
    $gt.ForeColor = $Script:GoldColor
    
    $Script:RbTunnelQuick = New-Object System.Windows.Forms.RadioButton
    $Script:RbTunnelQuick.Text = "Quick Tunnel (temporary trycloudflare.com URL, new each start)"
    $Script:RbTunnelQuick.Location = New-Object System.Drawing.Point(15, 28)
    $Script:RbTunnelQuick.Size = New-Object System.Drawing.Size(650, 22)
    $Script:RbTunnelQuick.ForeColor = $Script:TxtColor
    $gt.Controls.Add($Script:RbTunnelQuick)
    
    $Script:RbTunnelDedicated = New-Object System.Windows.Forms.RadioButton
    $Script:RbTunnelDedicated.Text = "Dedicated Tunnel (named cloudflared tunnel, fixed custom domain)"
    $Script:RbTunnelDedicated.Location = New-Object System.Drawing.Point(15, 53)
    $Script:RbTunnelDedicated.Size = New-Object System.Drawing.Size(650, 22)
    $Script:RbTunnelDedicated.ForeColor = $Script:TxtColor
    $gt.Controls.Add($Script:RbTunnelDedicated)
    
    $ltn = New-Object System.Windows.Forms.Label
    $ltn.Text = "Tunnel Name:"
    $ltn.Location = New-Object System.Drawing.Point(15, 88)
    $ltn.Size = New-Object System.Drawing.Size(100, 25)
    $ltn.ForeColor = $Script:ParchColor
    $gt.Controls.Add($ltn)
    
    $Script:TxtTunnelName = New-Object System.Windows.Forms.TextBox
    $Script:TxtTunnelName.Location = New-Object System.Drawing.Point(120, 86)
    $Script:TxtTunnelName.Size = New-Object System.Drawing.Size(280, 25)
    $Script:TxtTunnelName.BackColor = $Script:BgMedium
    $Script:TxtTunnelName.ForeColor = $Script:TxtColor
    $gt.Controls.Add($Script:TxtTunnelName)
    
    $lth = New-Object System.Windows.Forms.Label
    $lth.Text = "Public Hostname:"
    $lth.Location = New-Object System.Drawing.Point(420, 88)
    $lth.Size = New-Object System.Drawing.Size(115, 25)
    $lth.ForeColor = $Script:ParchColor
    $gt.Controls.Add($lth)
    
    $Script:TxtTunnelHostname = New-Object System.Windows.Forms.TextBox
    $Script:TxtTunnelHostname.Location = New-Object System.Drawing.Point(535, 86)
    $Script:TxtTunnelHostname.Size = New-Object System.Drawing.Size(285, 25)
    $Script:TxtTunnelHostname.BackColor = $Script:BgMedium
    $Script:TxtTunnelHostname.ForeColor = $Script:TxtColor
    $gt.Controls.Add($Script:TxtTunnelHostname)
    
    $lhelp = New-Object System.Windows.Forms.Label
    $lhelp.Text = "Dedicated mode assumes you've already run 'cloudflared tunnel login/create <name>', added an ingress rule to http://localhost:3000 in its config.yml, and routed DNS. Tunnel Name is what's passed to 'cloudflared tunnel run'; Public Hostname is just used to display/copy the URL here."
    $lhelp.Location = New-Object System.Drawing.Point(15, 118)
    $lhelp.Size = New-Object System.Drawing.Size(805, 45)
    $lhelp.ForeColor = $Script:ParchColor
    $lhelp.Font = New-Object System.Drawing.Font("Segoe UI", 8)
    $gt.Controls.Add($lhelp)
    
    $btnSaveTunnel = New-Object System.Windows.Forms.Button
    $btnSaveTunnel.Text = "Save Tunnel Settings"
    $btnSaveTunnel.Location = New-Object System.Drawing.Point(15, 165)
    $btnSaveTunnel.Size = New-Object System.Drawing.Size(200, 28)
    $btnSaveTunnel.BackColor = $Script:AccentColor
    $btnSaveTunnel.ForeColor = [System.Drawing.Color]::White
    $btnSaveTunnel.FlatStyle = "Flat"
    $btnSaveTunnel.Add_Click({
        $mode = "Quick"
        if ($Script:RbTunnelDedicated.Checked) { $mode = "Dedicated" }
        if ($mode -eq "Dedicated" -and -not $Script:TxtTunnelName.Text.Trim()) {
            Show-ErrorDialog -Message "Enter a Tunnel Name before saving Dedicated mode (the name you gave 'cloudflared tunnel create')."
            return
        }
        Save-TunnelSettings -TunnelMode $mode -DedicatedTunnelName $Script:TxtTunnelName.Text.Trim() -DedicatedHostname $Script:TxtTunnelHostname.Text.Trim()
        Update-ServerStatus
    })
    $gt.Controls.Add($btnSaveTunnel)
    
    $toggleTunnelFields = {
        $enabled = $Script:RbTunnelDedicated.Checked
        $Script:TxtTunnelName.Enabled = $enabled
        $Script:TxtTunnelHostname.Enabled = $enabled
    }
    $Script:RbTunnelQuick.Add_CheckedChanged($toggleTunnelFields)
    $Script:RbTunnelDedicated.Add_CheckedChanged($toggleTunnelFields)
    
    # Populate from whatever was loaded off disk at startup
    if ($Script:TunnelMode -eq "Dedicated") {
        $Script:RbTunnelDedicated.Checked = $true
    } else {
        $Script:RbTunnelQuick.Checked = $true
    }
    $Script:TxtTunnelName.Text = $Script:DedicatedTunnelName
    $Script:TxtTunnelHostname.Text = $Script:DedicatedHostname
    & $toggleTunnelFields
    
    $TabPage.Controls.Add($gt)
}

function Update-ServerStatus {
    if (-not $Script:LblServerStatus) { return }
    $node = Test-NodeInstalled
    if ($node.Installed) {
        $Script:LblNodeStatus.Text = "Installed - " + $node.Version
        $Script:LblNodeStatus.ForeColor = $Script:GreenColor
    } else {
        $Script:LblNodeStatus.Text = "NOT INSTALLED"
        $Script:LblNodeStatus.ForeColor = $Script:RedColor
    }
    $cf = Test-CloudflaredInstalled
    if ($cf.Installed) {
        $b = "system"
        if ($cf.Bundled) { $b = "bundled" }
        $Script:LblCfStatus.Text = "Installed (" + $b + ")"
        $Script:LblCfStatus.ForeColor = $Script:GreenColor
    } else {
        $Script:LblCfStatus.Text = "NOT INSTALLED"
        $Script:LblCfStatus.ForeColor = $Script:RedColor
    }
    if ($Script:ServerProcess -and -not $Script:ServerProcess.HasExited) {
        $Script:LblServerStatus.Text = "RUNNING (PID " + $Script:ServerProcess.Id + ")"
        $Script:LblServerStatus.ForeColor = $Script:GreenColor
        $Script:LblLocalUrl.Text = "http://localhost:3000"
    } else {
        $Script:LblServerStatus.Text = "Stopped"
        $Script:LblServerStatus.ForeColor = $Script:RedColor
        $Script:LblLocalUrl.Text = "(not running)"
        $Script:ServerProcess = $null
    }
    if ($Script:TunnelUrl) {
        $Script:LblPubUrl.Text = $Script:TunnelUrl
    } elseif ($Script:TunnelMode -eq "Dedicated") {
        $Script:LblPubUrl.Text = "(no tunnel - Dedicated mode)"
    } else {
        $Script:LblPubUrl.Text = "(no tunnel - Quick mode)"
    }
    if ($Script:BtnStartPublic) {
        if ($Script:TunnelMode -eq "Dedicated") {
            $Script:BtnStartPublic.Text = "Start Server + Public (Dedicated)"
        } else {
            $Script:BtnStartPublic.Text = "Start Server + Public (Quick)"
        }
    }
}

# ============================================================
# GUI - HOMEBREW TAB
# ============================================================

function Add-HomebrewTab {
    param($TabPage)
    $TabPage.AutoScroll = $true
    $g = New-Object System.Windows.Forms.GroupBox
    $g.Text = "Homebrew Files"
    $g.Location = New-Object System.Drawing.Point(10, 10)
    $g.Size = New-Object System.Drawing.Size(420, 390)
    $g.ForeColor = $Script:GoldColor
    
    $Script:HomebrewList = New-Object System.Windows.Forms.CheckedListBox
    $Script:HomebrewList.Location = New-Object System.Drawing.Point(10, 30)
    $Script:HomebrewList.Size = New-Object System.Drawing.Size(400, 260)
    $Script:HomebrewList.BackColor = [System.Drawing.Color]::FromArgb(20, 20, 40)
    $Script:HomebrewList.ForeColor = $Script:TxtColor
    $Script:HomebrewList.Font = New-Object System.Drawing.Font("Consolas", 9)
    $Script:HomebrewList.CheckOnClick = $true
    $Script:HomebrewFileData = @()
    
    $Script:HomebrewList.Add_ItemCheck({
        param($sender, $e)
        $index = $e.Index
        $willBeChecked = ($e.NewValue -eq [System.Windows.Forms.CheckState]::Checked)
        if ($index -lt $Script:HomebrewFileData.Count) {
            $fd = $Script:HomebrewFileData[$index]
            Toggle-HomebrewFile -FullPath $fd.FullPath -Enable $willBeChecked | Out-Null
            Start-Sleep -Milliseconds 100
            Update-HomebrewList
        }
    })
    
    $Script:HomebrewList.Add_SelectedIndexChanged({
        $idx = $Script:HomebrewList.SelectedIndex
        if ($idx -ge 0 -and $idx -lt $Script:HomebrewFileData.Count) {
            $fd = $Script:HomebrewFileData[$idx]
            $prev = Preview-HomebrewFile -FullPath $fd.FullPath
            $status = "Disabled"
            if ($fd.Enabled) { $status = "Enabled" }
            $Script:HomebrewPreview.Text = "File: " + $fd.DisplayName + "`r`n" + "Folder: " + $fd.Folder + "`r`n" + "Size: " + $fd.Size + " KB`r`n" + "Status: " + $status + "`r`n`r`n---`r`n`r`n" + $prev
        }
    })
    
    $g.Controls.Add($Script:HomebrewList)
    
    $b1 = New-Object System.Windows.Forms.Button
    $b1.Text = "Refresh"
    $b1.Location = New-Object System.Drawing.Point(10, 300)
    $b1.Size = New-Object System.Drawing.Size(130, 30)
    $b1.BackColor = $Script:BgMedium
    $b1.ForeColor = $Script:GoldColor
    $b1.FlatStyle = "Flat"
    $b1.Add_Click({ Update-HomebrewList })
    $g.Controls.Add($b1)
    
    $b2 = New-Object System.Windows.Forms.Button
    $b2.Text = "Import Raw File..."
    $b2.Location = New-Object System.Drawing.Point(150, 300)
    $b2.Size = New-Object System.Drawing.Size(130, 30)
    $b2.BackColor = $Script:GreenColor
    $b2.ForeColor = [System.Drawing.Color]::White
    $b2.FlatStyle = "Flat"
    $b2.Add_Click({
        if (Import-HomebrewFile) {
            Update-HomebrewList
        }
    })
    $g.Controls.Add($b2)
    
    $b3 = New-Object System.Windows.Forms.Button
    $b3.Text = "Open Folder"
    $b3.Location = New-Object System.Drawing.Point(290, 300)
    $b3.Size = New-Object System.Drawing.Size(120, 30)
    $b3.BackColor = $Script:BgMedium
    $b3.ForeColor = $Script:GoldColor
    $b3.FlatStyle = "Flat"
    $b3.Add_Click({
        if (Test-Path $Script:HomebrewPath) {
            Start-Process explorer.exe $Script:HomebrewPath
        }
    })
    $g.Controls.Add($b3)
    
    $b4 = New-Object System.Windows.Forms.Button
    $b4.Text = "Import && Convert Compendium..."
    $b4.Location = New-Object System.Drawing.Point(10, 340)
    $b4.Size = New-Object System.Drawing.Size(400, 32)
    $b4.BackColor = $Script:GoldColor
    $b4.ForeColor = [System.Drawing.Color]::Black
    $b4.FlatStyle = "Flat"
    $b4.Font = New-Object System.Drawing.Font("Segoe UI", 9, [System.Drawing.FontStyle]::Bold)
    $b4.Add_Click({
        $dlg = New-Object System.Windows.Forms.OpenFileDialog
        $dlg.Filter = "JSON Files (*.json)|*.json"
        $dlg.Title = "Select compendium export to convert"
        if ($dlg.ShowDialog() -ne [System.Windows.Forms.DialogResult]::OK) { return }
        
        $srcLabel = Show-InputDialog -Message "Label this homebrew source (shown in-app, e.g. the publisher/book name):" -Title "Homebrew Source" -DefaultValue "Homebrew"
        if ($null -eq $srcLabel) { return }
        if (Test-Empty $srcLabel) { $srcLabel = "Homebrew" }
        
        $result = Convert-HomebrewCompendiumFile -SourcePath $dlg.FileName -SourceLabel $srcLabel
        if ($result) {
            $lines = @()
            foreach ($t in $result.Summary.Keys) {
                $s = $result.Summary[$t]
                $lines += ($t + ": " + $s.Added + " new, " + $s.Updated + " updated (" + $s.Total + " total)")
            }
            if ($result.Skipped.Count -gt 0) {
                foreach ($lbl in $result.Skipped.Keys) {
                    $lines += ("Skipped '" + $lbl + "': " + $result.Skipped[$lbl] + " item(s) -- unrecognized category")
                }
            }
            if ($lines.Count -eq 0) { $lines += "Nothing recognized to import." }
            Show-InfoDialog -Message ($lines -join "`r`n") -Title "Import Complete"
            Update-HomebrewList
        }
    })
    $g.Controls.Add($b4)
    
    $TabPage.Controls.Add($g)
    
    $g2 = New-Object System.Windows.Forms.GroupBox
    $g2.Text = "File Preview"
    $g2.Location = New-Object System.Drawing.Point(440, 10)
    $g2.Size = New-Object System.Drawing.Size(410, 400)
    $g2.ForeColor = $Script:GoldColor
    
    $Script:HomebrewPreview = New-Object System.Windows.Forms.TextBox
    $Script:HomebrewPreview.Multiline = $true
    $Script:HomebrewPreview.ReadOnly = $true
    $Script:HomebrewPreview.ScrollBars = "Vertical"
    $Script:HomebrewPreview.Location = New-Object System.Drawing.Point(10, 30)
    $Script:HomebrewPreview.Size = New-Object System.Drawing.Size(390, 360)
    $Script:HomebrewPreview.BackColor = [System.Drawing.Color]::FromArgb(20, 20, 40)
    $Script:HomebrewPreview.ForeColor = $Script:ParchColor
    $Script:HomebrewPreview.Font = New-Object System.Drawing.Font("Consolas", 9)
    $Script:HomebrewPreview.Text = "Select a file to preview"
    $g2.Controls.Add($Script:HomebrewPreview)
    
    $TabPage.Controls.Add($g2)
}

function Update-HomebrewList {
    if (-not $Script:HomebrewList) { return }
    $Script:HomebrewList.Items.Clear()
    $Script:HomebrewFileData = @()
    $files = Get-HomebrewFiles
    if ($files.Count -eq 0) {
        $Script:HomebrewList.Items.Add("(no homebrew files)", $false) | Out-Null
        $Script:HomebrewFileData += @{}
        return
    }
    foreach ($f in $files) {
        $label = $f.DisplayName + "  [" + $f.Folder + "]  " + $f.Size + " KB"
        $Script:HomebrewList.Items.Add($label, $f.Enabled) | Out-Null
        $Script:HomebrewFileData += $f
    }
}

# ============================================================
# GUI - IMAGES TAB
# ============================================================
# Lets the DM copy/import image files straight into the folders
# server.js serves art from. A couple of these folders (Backgrounds,
# LoadingScreens) have no upload endpoint in the web app at all, so this
# tab is the only way to populate them short of dragging files into
# Explorer manually.

# Central list of every image "slot" the app knows about. Add an entry
# here and it automatically gets a row in the category list, its own
# folder, and its own size/format guidance -- nothing else to touch.
function Get-ImageCategories {
    return @(
        [PSCustomObject]@{
            Name       = "Backgrounds"
            Folder     = $Script:BackgroundsFolder
            Extensions = @("jpg","jpeg","png","webp","gif")
            MaxMB      = 8
            Desc       = "Full-page background art behind the app. Landscape, 1920x1080 or larger recommended. JPG/PNG/WEBP/GIF. The server doesn't enforce a size cap, but keep it under ~8MB so pages load quickly. No web upload option -- add files here directly."
        },
        [PSCustomObject]@{
            Name       = "Avatars - Characters"
            Folder     = Join-Path $Script:AvatarsFolder "Characters"
            Extensions = @("png","jpg","jpeg","webp","gif")
            MaxMB      = 10
            Desc       = "Player character portraits shown on character sheets. Square works best, 512x512 recommended. PNG/JPG/WEBP/GIF, max 10MB (server-enforced when uploaded from the web app)."
        },
        [PSCustomObject]@{
            Name       = "Avatars - NPCs"
            Folder     = Join-Path $Script:AvatarsFolder "NPCs"
            Extensions = @("png","jpg","jpeg","webp","gif")
            MaxMB      = 10
            Desc       = "NPC portraits. Square works best, 512x512 recommended. PNG/JPG/WEBP/GIF, max 10MB (server-enforced when uploaded from the web app)."
        },
        [PSCustomObject]@{
            Name       = "Avatars - Factions"
            Folder     = Join-Path $Script:AvatarsFolder "Factions"
            Extensions = @("png","jpg","jpeg","webp","gif")
            MaxMB      = 10
            Desc       = "Faction crests/emblems. Square, 512x512 recommended -- a transparent PNG usually looks best. Max 10MB (server-enforced when uploaded from the web app)."
        },
        [PSCustomObject]@{
            Name       = "Avatars - Locations"
            Folder     = Join-Path $Script:AvatarsFolder "Locations"
            Extensions = @("png","jpg","jpeg","webp","gif")
            MaxMB      = 10
            Desc       = "Location artwork. Square or landscape, 512x512 or larger. Max 10MB (server-enforced when uploaded from the web app)."
        },
        [PSCustomObject]@{
            Name       = "Item Icons"
            Folder     = $Script:IconsFolder
            Extensions = @("png","jpg","jpeg","webp","gif","svg")
            MaxMB      = 2
            Desc       = "Small icons for ledger/inventory items. Square, 128x128 to 256x256 recommended. PNG with a transparent background (or SVG) works best. Max 2MB (server-enforced when uploaded from the web app)."
        },
        [PSCustomObject]@{
            Name       = "War Table Backgrounds"
            Folder     = $Script:WarTableFolder
            Extensions = @("png","jpg","jpeg","webp","gif")
            MaxMB      = 10
            Desc       = "Mission board backgrounds. Landscape, 1600x900 or larger recommended. Max 10MB (server-enforced when uploaded from the web app)."
        },
        [PSCustomObject]@{
            Name       = "Loading Screens"
            Folder     = $Script:LoadingScreensFolder
            Extensions = @("png","jpg","jpeg","webp","gif")
            MaxMB      = 8
            Desc       = "Full-screen art shown while the campaign loads. Landscape, 1920x1080 or larger. Optionally add a portrait companion named the same but with a `_mob` suffix (e.g. tavern.jpg + tavern_mob.jpg) for mobile. No web upload option -- add files here directly. Keep under ~8MB."
        },
        [PSCustomObject]@{
            Name       = "Maps"
            Folder     = $Script:MapsFolder
            Extensions = @("png","jpg","jpeg","webp","gif")
            MaxMB      = 20
            Desc       = "World/dungeon map images. These can be large and high-resolution. PNG/JPG/WEBP/GIF, max 20MB (server-enforced when uploaded from the web app)."
        }
    )
}

function Get-ImageCategoryByName {
    param([string]$Name)
    return (Get-ImageCategories) | Where-Object { $_.Name -eq $Name } | Select-Object -First 1
}

function Get-ImageFilesForCategory {
    param($Category)
    if (-not (Test-Path $Category.Folder)) {
        New-Item -ItemType Directory -Path $Category.Folder -Force | Out-Null
    }
    $extPattern = "\.(" + ($Category.Extensions -join "|") + ")$"
    return Get-ChildItem -Path $Category.Folder -File -ErrorAction SilentlyContinue |
        Where-Object { $_.Name -match $extPattern } |
        Sort-Object -Property Name
}

function Import-ImageFiles {
    param($Category)
    if (-not (Test-Path $Category.Folder)) {
        New-Item -ItemType Directory -Path $Category.Folder -Force | Out-Null
    }
    $extList = ($Category.Extensions | ForEach-Object { "*." + $_ }) -join ";"
    $filterLabel = "Image Files (" + $extList + ")"
    $dlg = New-Object System.Windows.Forms.OpenFileDialog
    $dlg.Filter = $filterLabel + "|" + $extList + "|All Files (*.*)|*.*"
    $dlg.Title = "Import Images - " + $Category.Name
    $dlg.Multiselect = $true
    if ($dlg.ShowDialog() -ne [System.Windows.Forms.DialogResult]::OK) {
        return $false
    }
    $imported = 0
    foreach ($src in $dlg.FileNames) {
        $fname = [System.IO.Path]::GetFileName($src)
        $ext = [System.IO.Path]::GetExtension($src).TrimStart(".").ToLower()
        if ($Category.Extensions -notcontains $ext) {
            Write-Status ("Skipped (unsupported type): " + $fname) "Warning"
            continue
        }
        $sizeMB = [System.Math]::Round((Get-Item $src).Length / 1MB, 2)
        if ($sizeMB -gt $Category.MaxMB) {
            $msg = $fname + " is " + $sizeMB + "MB, larger than the " + $Category.MaxMB + "MB recommended for " + $Category.Name + ". Copy it anyway?"
            if (-not (Show-ConfirmDialog -Message $msg -Title "Large File")) {
                Write-Status ("Skipped (too large): " + $fname) "Warning"
                continue
            }
        }
        $dest = Join-Path $Category.Folder $fname
        if (Test-Path $dest) {
            if (-not (Show-ConfirmDialog -Message ($fname + " already exists in " + $Category.Name + ". Overwrite?"))) {
                continue
            }
        }
        try {
            Copy-Item -Path $src -Destination $dest -Force
            Write-Status ("Imported: " + $fname + " -> " + $Category.Name) "Success"
            $imported++
        } catch {
            Write-Status ("Failed to import " + $fname + ": " + $_.Exception.Message) "Error"
        }
    }
    return $imported -gt 0
}

function Remove-SelectedImageFile {
    param([string]$FullPath)
    if (-not (Test-Path $FullPath)) { return $false }
    $name = [System.IO.Path]::GetFileName($FullPath)
    if (-not (Show-ConfirmDialog -Message ("Delete " + $name + "? This can't be undone.") -Title "Delete Image")) {
        return $false
    }
    try {
        Remove-Item -Path $FullPath -Force
        Write-Status ("Deleted: " + $name) "Success"
        return $true
    } catch {
        Write-Status ("Failed to delete " + $name + ": " + $_.Exception.Message) "Error"
        return $false
    }
}

# Reads the file into memory before handing it to System.Drawing so the
# PictureBox doesn't keep a file lock on it (which would block deleting or
# overwriting the file while it's selected).
function Get-ImagePreviewBitmap {
    param([string]$FullPath)
    try {
        $bytes = [System.IO.File]::ReadAllBytes($FullPath)
        $ms = New-Object System.IO.MemoryStream(,$bytes)
        return [System.Drawing.Image]::FromStream($ms)
    } catch {
        return $null
    }
}

function Add-ImagesTab {
    param($TabPage)

    # --- Category list (left) ---
    $gCat = New-Object System.Windows.Forms.GroupBox
    $gCat.Text = "Image Category"
    $gCat.Location = New-Object System.Drawing.Point(10, 10)
    $gCat.Size = New-Object System.Drawing.Size(190, 400)
    $gCat.ForeColor = $Script:GoldColor

    $Script:ImageCategoryList = New-Object System.Windows.Forms.ListBox
    $Script:ImageCategoryList.Location = New-Object System.Drawing.Point(10, 25)
    $Script:ImageCategoryList.Size = New-Object System.Drawing.Size(170, 365)
    $Script:ImageCategoryList.BackColor = [System.Drawing.Color]::FromArgb(20, 20, 40)
    $Script:ImageCategoryList.ForeColor = $Script:TxtColor
    $Script:ImageCategoryList.Font = New-Object System.Drawing.Font("Segoe UI", 9)
    foreach ($cat in (Get-ImageCategories)) {
        $Script:ImageCategoryList.Items.Add($cat.Name) | Out-Null
    }
    $Script:ImageCategoryList.Add_SelectedIndexChanged({ Update-ImageCategoryView })
    $gCat.Controls.Add($Script:ImageCategoryList)
    $TabPage.Controls.Add($gCat)

    # --- Description + file list (middle) ---
    $gFiles = New-Object System.Windows.Forms.GroupBox
    $gFiles.Text = "Files"
    $gFiles.Location = New-Object System.Drawing.Point(210, 10)
    $gFiles.Size = New-Object System.Drawing.Size(320, 400)
    $gFiles.ForeColor = $Script:GoldColor

    $Script:ImageDescBox = New-Object System.Windows.Forms.TextBox
    $Script:ImageDescBox.Multiline = $true
    $Script:ImageDescBox.ReadOnly = $true
    $Script:ImageDescBox.ScrollBars = "Vertical"
    $Script:ImageDescBox.Location = New-Object System.Drawing.Point(10, 25)
    $Script:ImageDescBox.Size = New-Object System.Drawing.Size(300, 85)
    $Script:ImageDescBox.BackColor = [System.Drawing.Color]::FromArgb(20, 20, 40)
    $Script:ImageDescBox.ForeColor = $Script:ParchColor
    $Script:ImageDescBox.Font = New-Object System.Drawing.Font("Segoe UI", 8.5)
    $gFiles.Controls.Add($Script:ImageDescBox)

    $Script:ImageFileList = New-Object System.Windows.Forms.ListBox
    $Script:ImageFileList.Location = New-Object System.Drawing.Point(10, 115)
    $Script:ImageFileList.Size = New-Object System.Drawing.Size(300, 225)
    $Script:ImageFileList.BackColor = [System.Drawing.Color]::FromArgb(20, 20, 40)
    $Script:ImageFileList.ForeColor = $Script:TxtColor
    $Script:ImageFileList.Font = New-Object System.Drawing.Font("Consolas", 9)
    $Script:ImageFileData = @()
    $Script:ImageFileList.Add_SelectedIndexChanged({ Update-ImagePreview })
    $gFiles.Controls.Add($Script:ImageFileList)

    $biImport = New-Object System.Windows.Forms.Button
    $biImport.Text = "Import..."
    $biImport.Location = New-Object System.Drawing.Point(10, 350)
    $biImport.Size = New-Object System.Drawing.Size(95, 32)
    $biImport.BackColor = $Script:GreenColor
    $biImport.ForeColor = [System.Drawing.Color]::White
    $biImport.FlatStyle = "Flat"
    $biImport.Add_Click({
        $cat = Get-ImageCategoryByName -Name $Script:ImageCategoryList.SelectedItem
        if ($cat -and (Import-ImageFiles -Category $cat)) {
            Update-ImageFileListForCategory -Category $cat
        }
    })
    $gFiles.Controls.Add($biImport)

    $biOpen = New-Object System.Windows.Forms.Button
    $biOpen.Text = "Open Folder"
    $biOpen.Location = New-Object System.Drawing.Point(112, 350)
    $biOpen.Size = New-Object System.Drawing.Size(95, 32)
    $biOpen.BackColor = $Script:BgMedium
    $biOpen.ForeColor = $Script:GoldColor
    $biOpen.FlatStyle = "Flat"
    $biOpen.Add_Click({
        $cat = Get-ImageCategoryByName -Name $Script:ImageCategoryList.SelectedItem
        if ($cat) {
            if (-not (Test-Path $cat.Folder)) { New-Item -ItemType Directory -Path $cat.Folder -Force | Out-Null }
            Start-Process explorer.exe $cat.Folder
        }
    })
    $gFiles.Controls.Add($biOpen)

    $biDelete = New-Object System.Windows.Forms.Button
    $biDelete.Text = "Delete"
    $biDelete.Location = New-Object System.Drawing.Point(214, 350)
    $biDelete.Size = New-Object System.Drawing.Size(96, 32)
    $biDelete.BackColor = $Script:RedColor
    $biDelete.ForeColor = [System.Drawing.Color]::White
    $biDelete.FlatStyle = "Flat"
    $biDelete.Add_Click({
        $idx = $Script:ImageFileList.SelectedIndex
        if ($idx -ge 0 -and $idx -lt $Script:ImageFileData.Count) {
            $fd = $Script:ImageFileData[$idx]
            $cat = Get-ImageCategoryByName -Name $Script:ImageCategoryList.SelectedItem
            if ($fd.FullPath -and (Remove-SelectedImageFile -FullPath $fd.FullPath)) {
                Update-ImageFileListForCategory -Category $cat
            }
        }
    })
    $gFiles.Controls.Add($biDelete)

    $TabPage.Controls.Add($gFiles)

    # --- Preview (right) ---
    $gPrev = New-Object System.Windows.Forms.GroupBox
    $gPrev.Text = "Preview"
    $gPrev.Location = New-Object System.Drawing.Point(540, 10)
    $gPrev.Size = New-Object System.Drawing.Size(310, 400)
    $gPrev.ForeColor = $Script:GoldColor

    $Script:ImagePreviewBox = New-Object System.Windows.Forms.PictureBox
    $Script:ImagePreviewBox.Location = New-Object System.Drawing.Point(10, 25)
    $Script:ImagePreviewBox.Size = New-Object System.Drawing.Size(290, 260)
    $Script:ImagePreviewBox.BackColor = [System.Drawing.Color]::FromArgb(20, 20, 40)
    $Script:ImagePreviewBox.BorderStyle = "FixedSingle"
    $Script:ImagePreviewBox.SizeMode = "Zoom"
    $gPrev.Controls.Add($Script:ImagePreviewBox)

    $Script:ImagePreviewInfo = New-Object System.Windows.Forms.TextBox
    $Script:ImagePreviewInfo.Multiline = $true
    $Script:ImagePreviewInfo.ReadOnly = $true
    $Script:ImagePreviewInfo.ScrollBars = "Vertical"
    $Script:ImagePreviewInfo.Location = New-Object System.Drawing.Point(10, 295)
    $Script:ImagePreviewInfo.Size = New-Object System.Drawing.Size(290, 95)
    $Script:ImagePreviewInfo.BackColor = [System.Drawing.Color]::FromArgb(20, 20, 40)
    $Script:ImagePreviewInfo.ForeColor = $Script:ParchColor
    $Script:ImagePreviewInfo.Font = New-Object System.Drawing.Font("Consolas", 8.5)
    $Script:ImagePreviewInfo.Text = "Select a file to preview"
    $gPrev.Controls.Add($Script:ImagePreviewInfo)

    $TabPage.Controls.Add($gPrev)

    if ($Script:ImageCategoryList.Items.Count -gt 0) {
        $Script:ImageCategoryList.SelectedIndex = 0
    }
}

function Update-ImageCategoryView {
    if (-not $Script:ImageCategoryList -or -not $Script:ImageCategoryList.SelectedItem) { return }
    $cat = Get-ImageCategoryByName -Name $Script:ImageCategoryList.SelectedItem
    if (-not $cat) { return }
    $Script:ImageDescBox.Text = $cat.Desc
    Update-ImageFileListForCategory -Category $cat
}

function Update-ImageFileListForCategory {
    param($Category)
    if (-not $Script:ImageFileList) { return }
    $Script:ImageFileList.Items.Clear()
    $Script:ImageFileData = @()
    $Script:ImagePreviewBox.Image = $null
    $Script:ImagePreviewInfo.Text = "Select a file to preview"
    $files = Get-ImageFilesForCategory -Category $Category
    if (-not $files -or @($files).Count -eq 0) {
        $Script:ImageFileList.Items.Add("(no files in this folder)") | Out-Null
        $Script:ImageFileData += @{ FullPath = $null }
        return
    }
    foreach ($f in @($files)) {
        $sizeKb = [System.Math]::Round($f.Length / 1024, 1)
        $label = $f.Name + "  (" + $sizeKb + " KB)"
        $Script:ImageFileList.Items.Add($label) | Out-Null
        $Script:ImageFileData += @{ FullPath = $f.FullName; Name = $f.Name; SizeKB = $sizeKb }
    }
}

function Update-ImagePreview {
    if (-not $Script:ImageFileList) { return }
    $idx = $Script:ImageFileList.SelectedIndex
    if ($idx -lt 0 -or $idx -ge $Script:ImageFileData.Count) { return }
    $fd = $Script:ImageFileData[$idx]
    if (-not $fd.FullPath) { return }
    if ($Script:ImagePreviewBox.Image) {
        $Script:ImagePreviewBox.Image.Dispose()
        $Script:ImagePreviewBox.Image = $null
    }
    $ext = [System.IO.Path]::GetExtension($fd.FullPath).TrimStart(".").ToLower()
    if ($ext -eq "svg") {
        $Script:ImagePreviewInfo.Text = "File: " + $fd.Name + "`r`nSize: " + $fd.SizeKB + " KB`r`n`r`n(SVG preview not supported here -- use Open Folder to view it.)"
        return
    }
    $img = Get-ImagePreviewBitmap -FullPath $fd.FullPath
    if ($img) {
        $Script:ImagePreviewBox.Image = $img
        $Script:ImagePreviewInfo.Text = "File: " + $fd.Name + "`r`nDimensions: " + $img.Width + " x " + $img.Height + "`r`nSize: " + $fd.SizeKB + " KB"
    } else {
        $Script:ImagePreviewInfo.Text = "File: " + $fd.Name + "`r`nSize: " + $fd.SizeKB + " KB`r`n`r`n(Couldn't load a preview for this file.)"
    }
}

# ============================================================
# MAIN WINDOW
# ============================================================

function New-CampaignManagerWindow {
    $form = New-Object System.Windows.Forms.Form
    $form.Text = "Campaign Manager"
    $form.Size = New-Object System.Drawing.Size(900, 700)
    $form.StartPosition = "CenterScreen"
    $form.BackColor = $Script:BgDark
    $form.ForeColor = $Script:TxtColor
    $form.Font = New-Object System.Drawing.Font("Segoe UI", 9)
    $form.MinimumSize = New-Object System.Drawing.Size(800, 600)
    
    $header = New-Object System.Windows.Forms.Label
    $header.Text = "CAMPAIGN MANAGER"
    $header.Font = New-Object System.Drawing.Font("Segoe UI Semibold", 17)
    $header.ForeColor = $Script:GoldColor
    $header.BackColor = $Script:BgMedium
    $header.Location = New-Object System.Drawing.Point(0, 0)
    $header.Size = New-Object System.Drawing.Size(900, 50)
    $header.TextAlign = "MiddleCenter"
    $header.Dock = "Top"
    $form.Controls.Add($header)

    $accentBar = New-Object System.Windows.Forms.Panel
    $accentBar.BackColor = $Script:AccentColor
    $accentBar.Height = 3
    $accentBar.Dock = "Top"
    $form.Controls.Add($accentBar)
    
    $tabs = New-Object System.Windows.Forms.TabControl
    $tabs.Location = New-Object System.Drawing.Point(10, 60)
    $tabs.Size = New-Object System.Drawing.Size(870, 450)
    $tabs.Anchor = "Top,Bottom,Left,Right"
    $tabs.Font = New-Object System.Drawing.Font("Segoe UI", 10)
    
    $t1 = New-Object System.Windows.Forms.TabPage
    $t1.Text = "Campaign"
    $t1.BackColor = $Script:BgMedium
    Add-CampaignTab -TabPage $t1
    
    $t2 = New-Object System.Windows.Forms.TabPage
    $t2.Text = "Characters"
    $t2.BackColor = $Script:BgMedium
    Add-CharactersTab -TabPage $t2
    
    $t3 = New-Object System.Windows.Forms.TabPage
    $t3.Text = "Server && Sharing"
    $t3.BackColor = $Script:BgMedium
    Add-ServerTab -TabPage $t3
    
    $t4 = New-Object System.Windows.Forms.TabPage
    $t4.Text = "Data Management"
    $t4.BackColor = $Script:BgMedium
    Add-DataManagementTab -TabPage $t4
    
    $t5 = New-Object System.Windows.Forms.TabPage
    $t5.Text = "Homebrew"
    $t5.BackColor = $Script:BgMedium
    Add-HomebrewTab -TabPage $t5
    
    $t6 = New-Object System.Windows.Forms.TabPage
    $t6.Text = "Images"
    $t6.BackColor = $Script:BgMedium
    Add-ImagesTab -TabPage $t6
    
    $tabs.Controls.AddRange(@($t1, $t2, $t3, $t4, $t5, $t6))
    $form.Controls.Add($tabs)
    
    $sl = New-Object System.Windows.Forms.Label
    $sl.Text = "Status Log:"
    $sl.Location = New-Object System.Drawing.Point(10, 520)
    $sl.Size = New-Object System.Drawing.Size(200, 20)
    $sl.ForeColor = $Script:GoldColor
    $sl.Font = New-Object System.Drawing.Font("Segoe UI", 9, [System.Drawing.FontStyle]::Bold)
    $sl.Anchor = "Bottom,Left"
    $form.Controls.Add($sl)
    
    $Script:StatusBox = New-Object System.Windows.Forms.TextBox
    $Script:StatusBox.Multiline = $true
    $Script:StatusBox.ScrollBars = "Vertical"
    $Script:StatusBox.ReadOnly = $true
    $Script:StatusBox.Location = New-Object System.Drawing.Point(10, 545)
    $Script:StatusBox.Size = New-Object System.Drawing.Size(870, 100)
    $Script:StatusBox.BackColor = [System.Drawing.Color]::FromArgb(15, 15, 30)
    $Script:StatusBox.ForeColor = $Script:ParchColor
    $Script:StatusBox.Font = New-Object System.Drawing.Font("Consolas", 8)
    $Script:StatusBox.Anchor = "Bottom,Left,Right"
    $form.Controls.Add($Script:StatusBox)
    
    $form.Add_FormClosing({
        if ($Script:ServerProcess -and -not $Script:ServerProcess.HasExited) {
            Stop-CampaignServer
        }
    })
    
    Set-ModernStyle -Control $form
    
    return $form
}

# ============================================================
# MAIN
# ============================================================

function Main {
    Check-Migration
    Initialize-Folders
    Load-TunnelSettings
    $form = New-CampaignManagerWindow
    $Script:MainForm = $form
    $form.Add_Shown({
        Write-Status "Campaign Manager started" "Success"
        Update-BackupList
        Update-InfoBox
        Update-CampaignHeader
        Update-CampaignStats
        Update-CharacterList
        Update-ServerStatus
        Update-HomebrewList
        Update-ImageCategoryView
    })
    [System.Windows.Forms.Application]::Run($form)
}

Main

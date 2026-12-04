<#
.SYNOPSIS
    Syncs the BOB configuration from Git before launch.
.DESCRIPTION
    This script:
    1. Checks that Git is installed
    2. Clones/updates the BOB config repository
    3. Syncs the files to ~/.bob/
    4. Launches BOB automatically after the sync

    The whole run is recorded in a log file ($LOG_FILE).
    - Blocking error (BOB not launched): the PowerShell window stays open.
    - Non-blocking issue: BOB is launched and opens the log as an alert
      (except for missing config.json / *.yaml files: warning only).
    - No issue: the window closes automatically.
.NOTES
    Author: Christophe SEPCHAT
    Date: 27/11/2026
#>

# =============================================
# ⚙️ CONFIGURATION (EDIT THESE)
# =============================================
$GITHUB_USER = "myLogin"  # GitHub LOGIN (NOT the e-mail) with access to the private repository (leave empty to use the default account)
$REPO_URL = if ($GITHUB_USER) { "https://$GITHUB_USER@github.com/MyRepo/bob-team-config.git" } else { "https://github.com/MyRepo/bob-team-config.git" }
$REPO_LOCAL_PATH = "$env:USERPROFILE\bob-team-config"
$BOB_CONFIG_DIR = "$env:USERPROFILE\.bob"
$BOB_EXE_PATH = "$env:USERPROFILE\AppData\Local\Programs\IBM Bob\IBM Bob.exe"  # Path to the BOB executable
$LOG_FILE = "$env:LOCALAPPDATA\bob-sync\sync-bob.log"  # Log of the last run

# =============================================
# 🎯 MAIN SCRIPT
# =============================================

# Display colors
$RED = [System.ConsoleColor]::Red
$GREEN = [System.ConsoleColor]::Green
$YELLOW = [System.ConsoleColor]::Yellow
$WHITE = [System.ConsoleColor]::White

# Non-blocking issues encountered during the run
$script:Anomalies = @()

function Write-Status([string]$message, [System.ConsoleColor]$color = $WHITE) {
    Write-Host "[$(Get-Date -Format 'HH:mm:ss')]" -NoNewline
    Write-Host " $message" -ForegroundColor $color
}

# Reports a non-blocking issue (BOB will be launched with the log open)
function Add-Anomaly([string]$message) {
    Write-Status "⚠️  ISSUE: $message" $YELLOW
    $script:Anomalies += $message
}

function Stop-Log {
    try { Stop-Transcript | Out-Null } catch { }
}

# Ends the script; on error, keeps the window open so the message can be read
function Stop-Script([int]$code = 0) {
    if ($code -ne 0) {
        Write-Status "Details in the log: $LOG_FILE" $YELLOW
    }
    Stop-Log
    if ($code -ne 0) {
        Read-Host "Press Enter to close" | Out-Null
    }
    exit $code
}

# Start logging (overwrites the log of the previous run)
New-Item -ItemType Directory -Path (Split-Path $LOG_FILE) -Force | Out-Null
Start-Transcript -Path $LOG_FILE -Force | Out-Null

# 1️⃣ Check that Git is installed
Write-Status "Checking Git..." $YELLOW
try {
    $gitVersion = git --version
    if (-not $gitVersion) { throw "Git not found" }
    Write-Status "Git is installed ($gitVersion)" $GREEN
} catch {
    Write-Status "ERROR: Git is not installed or not in the PATH" $RED
    Write-Status "Download Git: https://git-scm.com/download/win" $YELLOW
    Start-Process "https://git-scm.com/download/win"
    Stop-Script 1
}

# 2️⃣ Clone or update the repository
Write-Status "Syncing the configuration repository..." $YELLOW

# Create the local repository folder if it doesn't exist
if (-not (Test-Path $REPO_LOCAL_PATH)) {
    New-Item -ItemType Directory -Path $REPO_LOCAL_PATH -Force | Out-Null
    Write-Status "Folder $REPO_LOCAL_PATH created" $YELLOW
}

# Git output is piped to Write-Host so it also appears in the log
if (-not (Test-Path (Join-Path $REPO_LOCAL_PATH ".git"))) {
    # First run: clone the repository
    Write-Status "Cloning repository $REPO_URL..." $YELLOW
    git clone $REPO_URL $REPO_LOCAL_PATH 2>&1 | ForEach-Object { Write-Host "    $_" }
    if ($LASTEXITCODE -ne 0) {
        Write-Status "ERROR: Failed to clone the repository (code: $LASTEXITCODE)" $RED
        Write-Status "Check the URL and your Git permissions (private repository: authentication required)" $YELLOW
        Stop-Script 1
    }
    Write-Status "Repository cloned successfully" $GREEN
} else {
    # Update the existing repository
    Write-Status "Updating the existing repository..." $YELLOW
    git -C $REPO_LOCAL_PATH pull origin main 2>&1 | ForEach-Object { Write-Host "    $_" }
    if ($LASTEXITCODE -ne 0) {
        Write-Status "ERROR: Git update failed (code: $LASTEXITCODE)" $RED
        Write-Status "Check your network connection and your permissions" $YELLOW
        Stop-Script 1
    }
    Write-Status "Repository updated" $GREEN
}

# 3️⃣ Create the BOB config folder if it doesn't exist
if (-not (Test-Path $BOB_CONFIG_DIR)) {
    New-Item -ItemType Directory -Path $BOB_CONFIG_DIR | Out-Null
    Write-Status "Folder $BOB_CONFIG_DIR created" $YELLOW
}

# 4️⃣ Sync the files (robocopy on Windows)
Write-Status "Syncing configuration files..." $YELLOW

$SOURCE = "$REPO_LOCAL_PATH\.bob"
$DEST = $BOB_CONFIG_DIR

if (-not (Test-Path $SOURCE)) {
    Write-Status "ERROR: The .bob folder is missing from the repository ($SOURCE)" $RED
    Stop-Script 1
}

try {
    # /E: copies subfolders without deleting local files that are not in the repository
    robocopy $SOURCE $DEST /E /NP /NJH /NJS /R:1 /W:1 2>&1 | ForEach-Object { Write-Host "    $_" }

    if ($LASTEXITCODE -ge 8) {
        throw "robocopy error (code: $LASTEXITCODE)"
    }

    Write-Status "Files synced successfully" $GREEN
} catch {
    Add-Anomaly "robocopy sync failed ($_), retrying with Copy-Item"
    try {
        Copy-Item -Path "$SOURCE\*" -Destination $DEST -Recurse -Force -ErrorAction Stop
        Write-Status "Sync succeeded with Copy-Item" $GREEN
    } catch {
        Write-Status "ERROR: Unable to copy the files ($_)" $RED
        Stop-Script 1
    }
}

# 5️⃣ Check that the key files exist
$CRITICAL_FILES = @("custom_modes.yaml", "config.json")
$missingFiles = @()

foreach ($file in $CRITICAL_FILES) {
    $filePath = Join-Path -Path $BOB_CONFIG_DIR -ChildPath $file
    if (-not (Test-Path $filePath)) {
        $missingFiles += $file
    }
}

if ($missingFiles.Count -gt 0) {
    # Warning only (recorded in the log): does not open the log in BOB
    Write-Status "⚠️  Missing files in ${BOB_CONFIG_DIR}: $($missingFiles -join ', ') - check that the repository contains these files" $YELLOW
} else {
    Write-Status "All critical files are present" $GREEN
}

# 6️⃣ Launch BOB
if (-not (Test-Path $BOB_EXE_PATH)) {
    Write-Status "ERROR: BOB not found at: $BOB_EXE_PATH" $RED
    Write-Status "Please launch BOB manually or update BOB_EXE_PATH in the script" $YELLOW
    Stop-Script 1
}

$bobCommand = "`"$BOB_EXE_PATH`""
if ($script:Anomalies.Count -gt 0) {
    Write-Status "Sync completed with $($script:Anomalies.Count) issue(s):" $YELLOW
    $script:Anomalies | ForEach-Object { Write-Status "  - $_" $YELLOW }
    Write-Status "BOB will open with this log: $LOG_FILE" $YELLOW
    # The log is passed as an argument so that it opens in BOB
    $bobCommand += " `"$LOG_FILE`""
} else {
    Write-Status "Sync completed with no issues." $GREEN
}

Write-Status "Launching BOB..." $YELLOW
Stop-Log  # Close the log before BOB opens it

try {
    # Launch via WMI: BOB is fully detached from this PowerShell window
    # (no parent process or shared console) and stays open after it closes
    $result = Invoke-CimMethod -ClassName Win32_Process -MethodName Create -Arguments @{
        CommandLine      = $bobCommand
        CurrentDirectory = Split-Path $BOB_EXE_PATH
    }
    if ($result.ReturnValue -ne 0) { throw "Win32_Process.Create returned $($result.ReturnValue)" }
} catch {
    Write-Status "ERROR: Unable to launch BOB ($_)" $RED
    Stop-Script 1
}

# =============================================
# ✅ END OF SCRIPT
# =============================================
Write-Status "BOB is running!" $GREEN
Start-Sleep -Seconds 2
Stop-Script 0
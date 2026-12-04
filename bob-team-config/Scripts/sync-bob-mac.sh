#!/bin/bash

# =============================================
# ⚙️  CONFIGURATION (EDIT THESE)
# =============================================
REPO_URL="https://github.com/EquipeDevIBMI/bob-team-config.git"
REPO_LOCAL_PATH="$HOME/bob-team-config"
BOB_CONFIG_DIR="$HOME/.bob"
BOB_APP_PATH="/Applications/IBM Bob.app"  # Path to the BOB application

# =============================================
# 🎨 DISPLAY COLORS
# =============================================
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
WHITE='\033[1;37m'
NC='\033[0m' # No Color

# Print a message with a timestamp
log() {
    local color=$WHITE
    if [ "$2" = "red" ]; then color=$RED; fi
    if [ "$2" = "green" ]; then color=$GREEN; fi
    if [ "$2" = "yellow" ]; then color=$YELLOW; fi
    echo -e "${color}[$(date +'%H:%M:%S')] $1${NC}"
}

# =============================================
# 🎯 MAIN SCRIPT
# =============================================

# 1️⃣ Check that Git is installed
log "Checking Git..." "yellow"
if ! command -v git &> /dev/null; then
    log "ERROR: Git is not installed" "red"
    log "Install Git with: brew install git" "yellow"
    open "https://git-scm.com/download/mac"
    exit 1
fi
log "Git is installed ($(git --version))" "green"

# 2️⃣ Clone or update the repository
log "Syncing the configuration repository..." "yellow"

if [ ! -d "$REPO_LOCAL_PATH" ]; then
    # First run: clone the repository
    log "Cloning repository $REPO_URL..." "yellow"
    if ! git clone "$REPO_URL" "$REPO_LOCAL_PATH"; then
        log "ERROR: Failed to clone the repository" "red"
        log "Check the URL and your Git permissions" "yellow"
        exit 1
    fi
    log "Repository cloned successfully" "green"
else
    # Update the existing repository
    log "Updating the existing repository..." "yellow"
    cd "$REPO_LOCAL_PATH" || exit 1
    if ! git pull origin main; then
        log "ERROR: Git update failed" "red"
        log "Check your network connection and your permissions" "yellow"
        exit 1
    fi
    log "Repository updated" "green"
fi

# 3️⃣ Create the BOB config folder if it doesn't exist
if [ ! -d "$BOB_CONFIG_DIR" ]; then
    mkdir -p "$BOB_CONFIG_DIR"
    log "Folder $BOB_CONFIG_DIR created" "yellow"
fi

# 4️⃣ Sync the files (rsync)
log "Syncing configuration files..." "yellow"

if command -v rsync &> /dev/null; then
    # Use rsync if available
    if rsync -av --delete "$REPO_LOCAL_PATH/.bob/" "$BOB_CONFIG_DIR/"; then
        log "Files synced with rsync" "green"
    else
        log "ERROR: rsync failed" "red"
        log "Retrying with cp..." "yellow"
        cp -Rf "$REPO_LOCAL_PATH/.bob/." "$BOB_CONFIG_DIR/"
        log "Sync succeeded with cp" "green"
    fi
else
    # Use cp if rsync is not available
    cp -Rf "$REPO_LOCAL_PATH/.bob/." "$BOB_CONFIG_DIR/"
    log "Sync succeeded with cp" "green"
fi

# 5️⃣ Check that the key files exist
CRITICAL_FILES=("custom_modes.yaml" "config.json")
missing_files=()

for file in "${CRITICAL_FILES[@]}"; do
    if [ ! -f "$BOB_CONFIG_DIR/$file" ]; then
        missing_files+=("$file")
    fi
done

if [ ${#missing_files[@]} -gt 0 ]; then
    log "⚠️  Missing files: ${missing_files[*]}" "yellow"
    log "Check that your repository contains these files" "yellow"
else
    log "All critical files are present" "green"
fi

# 6️⃣ Launch BOB
log "Launching BOB..." "yellow"

if [ -d "$BOB_APP_PATH" ]; then
    open "$BOB_APP_PATH"
    log "BOB launched successfully!" "green"
else
    log "⚠️  BOB not found at: $BOB_APP_PATH" "yellow"
    log "Please launch BOB manually or update BOB_APP_PATH in the script" "yellow"
fi

# =============================================
# ✅ END OF SCRIPT
# =============================================
log "Sync complete. BOB is ready!" "green"
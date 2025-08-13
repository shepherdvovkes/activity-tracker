#!/bin/bash

# =============================================================================
# Setup Large External Disk for Activity Tracker
# =============================================================================
# This script sets up the directory structure on the external disk
# for storing PostgreSQL data and other activity tracking files

set -e  # Exit on any error

# =============================================================================
# CONFIGURATION
# =============================================================================

# Load environment variables
if [ -f .env ]; then
    set -a
    source .env
    set +a
else
    echo "Error: .env file not found. Please create it from env.example first."
    exit 1
fi

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# =============================================================================
# FUNCTIONS
# =============================================================================

print_status() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

print_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# =============================================================================
# MAIN EXECUTION
# =============================================================================

echo "=== Activity Tracker - External Disk Setup ==="
echo ""

# Check if external disk is mounted
EXTERNAL_DISK_PATH="/Volumes/DATA GOD"
ACTIVITY_TRACKER_PATH="${EXTERNAL_DISK_PATH}/activity_tracker"

if [ ! -d "$EXTERNAL_DISK_PATH" ]; then
    print_error "External disk '$EXTERNAL_DISK_PATH' is not mounted."
    echo ""
    echo "Please ensure the external disk is connected and mounted."
    echo "You can check available disks with: df -h"
    exit 1
fi

print_success "External disk found at: $EXTERNAL_DISK_PATH"

# Check available space
available_space=$(df -h "$EXTERNAL_DISK_PATH" | tail -1 | awk '{print $4}')
print_status "Available space: $available_space"

# Create directory structure
print_status "Creating directory structure..."

# Main activity tracker directory
mkdir -p "$ACTIVITY_TRACKER_PATH"
print_success "Created: $ACTIVITY_TRACKER_PATH"

# PostgreSQL data directory
POSTGRES_DATA_PATH="${ACTIVITY_TRACKER_PATH}/postgresql/data"
mkdir -p "$POSTGRES_DATA_PATH"
chmod 700 "$POSTGRES_DATA_PATH"
print_success "Created: $POSTGRES_DATA_PATH"

# Logs directory
LOGS_PATH="${ACTIVITY_TRACKER_PATH}/logs"
mkdir -p "$LOGS_PATH"
print_success "Created: $LOGS_PATH"

# Backups directory
BACKUPS_PATH="${ACTIVITY_TRACKER_PATH}/backups"
mkdir -p "$BACKUPS_PATH"
print_success "Created: $BACKUPS_PATH"

# Temporary files directory
TEMP_PATH="${ACTIVITY_TRACKER_PATH}/temp"
mkdir -p "$TEMP_PATH"
print_success "Created: $TEMP_PATH"

# Set proper permissions
print_status "Setting permissions..."
chmod 755 "$ACTIVITY_TRACKER_PATH"
chmod 755 "$LOGS_PATH"
chmod 755 "$BACKUPS_PATH"
chmod 755 "$TEMP_PATH"

# Create symbolic links for easy access
print_status "Creating symbolic links..."

# Create logs symlink in project directory
if [ ! -L "logs" ]; then
    ln -sf "$LOGS_PATH" "logs"
    print_success "Created logs symlink"
fi

# Create backups symlink
if [ ! -L "backups" ]; then
    ln -sf "$BACKUPS_PATH" "backups"
    print_success "Created backups symlink"
fi

# Create temp symlink
if [ ! -L "temp" ]; then
    ln -sf "$TEMP_PATH" "temp"
    print_success "Created temp symlink"
fi

# Create a .gitkeep file to preserve empty directories
touch "$LOGS_PATH/.gitkeep"
touch "$BACKUPS_PATH/.gitkeep"
touch "$TEMP_PATH/.gitkeep"

# Show final structure
echo ""
print_status "Directory structure created:"
echo ""
echo "External Disk Structure:"
echo "  $ACTIVITY_TRACKER_PATH/"
echo "  ├── postgresql/"
echo "  │   └── data/          (PostgreSQL database files)"
echo "  ├── logs/              (Application logs)"
echo "  ├── backups/           (Database backups)"
echo "  └── temp/              (Temporary files)"
echo ""
echo "Local Symlinks:"
echo "  logs/ -> $LOGS_PATH"
echo "  backups/ -> $BACKUPS_PATH"
echo "  temp/ -> $TEMP_PATH"
echo ""

print_success "External disk setup completed successfully!"
echo ""
echo "Next steps:"
echo "1. Copy .env.example to .env and configure your settings"
echo "2. Run: ./scripts/start_system.sh"
echo ""

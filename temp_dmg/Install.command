#!/bin/bash
# Activity Tracker Installer Script

echo "Installing Activity Tracker..."

# Check if running as root
if [ "$EUID" -eq 0 ]; then
    echo "Please don't run this as root"
    exit 1
fi

# Create application directory
APP_DIR="/Applications/ActivityTracker.app"
BACKUP_DIR="$HOME/ActivityTracker_backup_$(date +%Y%m%d_%H%M%S)"

# Backup existing installation
if [ -d "$APP_DIR" ]; then
    echo "Backing up existing installation..."
    mkdir -p "$BACKUP_DIR"
    cp -R "$APP_DIR" "$BACKUP_DIR/"
    rm -rf "$APP_DIR"
fi

# Copy application
echo "Installing ActivityTracker..."
cp -R "ActivityTracker.app" "$APP_DIR"

# Set permissions
chmod +x "$APP_DIR/Contents/MacOS/ActivityTracker"

# Create launch agent for auto-start
LAUNCH_AGENT_DIR="$HOME/Library/LaunchAgents"
LAUNCH_AGENT_FILE="$LAUNCH_AGENT_DIR/com.activitytracker.plist"

mkdir -p "$LAUNCH_AGENT_DIR"

cat > "$LAUNCH_AGENT_FILE" << EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>Label</key>
    <string>com.activitytracker</string>
    <key>ProgramArguments</key>
    <array>
        <string>$APP_DIR/Contents/MacOS/ActivityTracker</string>
    </array>
    <key>RunAtLoad</key>
    <true/>
    <key>KeepAlive</key>
    <true/>
</dict>
</plist>
EOF

# Load launch agent
launchctl load "$LAUNCH_AGENT_FILE"

echo "Activity Tracker installed successfully!"
echo "The application will start automatically on login."
echo "You can find it in Applications folder."

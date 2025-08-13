#!/usr/bin/env python3
"""
Professional DMG Creator for Activity Tracker
Creates a polished DMG installer with proper layout and branding
"""

import os
import sys
import subprocess
import shutil
from pathlib import Path

def run_command(command, cwd=None):
    """Run a shell command and return the result."""
    print(f"Running: {command}")
    result = subprocess.run(command, shell=True, cwd=cwd, capture_output=True, text=True)
    if result.returncode != 0:
        print(f"Error: {result.stderr}")
        return False
    print(f"Success: {result.stdout}")
    return True

def create_dmg_layout():
    """Create the DMG layout with background and proper positioning."""
    print("Creating DMG layout...")
    
    # Create temporary directory for DMG contents
    temp_dir = Path("temp_dmg")
    if temp_dir.exists():
        shutil.rmtree(temp_dir)
    temp_dir.mkdir()
    
    # Create Applications folder link
    apps_link = temp_dir / "Applications"
    if not apps_link.exists():
        os.symlink("/Applications", apps_link)
    
    # Copy the app
    app_source = Path("dist/ActivityTracker.app")
    if app_source.exists():
        shutil.copytree(app_source, temp_dir / "ActivityTracker.app")
    else:
        print("Error: ActivityTracker.app not found in dist/")
        return False
    
    # Create background image (simple text-based for now)
    create_background_image(temp_dir)
    
    return temp_dir

def create_background_image(temp_dir):
    """Create a simple background image for the DMG."""
    print("Creating background image...")
    
    # Create a simple SVG background
    svg_content = '''<?xml version="1.0" encoding="UTF-8"?>
<svg width="600" height="400" xmlns="http://www.w3.org/2000/svg">
  <defs>
    <linearGradient id="grad1" x1="0%" y1="0%" x2="100%" y2="100%">
      <stop offset="0%" style="stop-color:#4A90E2;stop-opacity:1" />
      <stop offset="100%" style="stop-color:#357ABD;stop-opacity:1" />
    </linearGradient>
  </defs>
  <rect width="600" height="400" fill="url(#grad1)"/>
  <text x="300" y="180" font-family="Arial, sans-serif" font-size="24" fill="white" text-anchor="middle">
    Activity Tracker
  </text>
  <text x="300" y="210" font-family="Arial, sans-serif" font-size="14" fill="white" text-anchor="middle">
    Drag to Applications folder to install
  </text>
</svg>'''
    
    svg_file = temp_dir / "background.svg"
    with open(svg_file, 'w') as f:
        f.write(svg_content)
    
    # Convert SVG to PNG using rsvg-convert (if available)
    if run_command("which rsvg-convert"):
        run_command(f"rsvg-convert -w 600 -h 400 {svg_file} -o {temp_dir}/background.png")
    else:
        print("Warning: rsvg-convert not available, using SVG background")

def create_dmg_with_hdiutil(temp_dir):
    """Create DMG using hdiutil with custom layout."""
    print("Creating DMG with hdiutil...")
    
    dmg_name = "ActivityTracker.dmg"
    
    # Remove existing DMG
    if Path(dmg_name).exists():
        os.remove(dmg_name)
    
    # Create DMG
    create_cmd = f"hdiutil create -volname 'ActivityTracker' -srcfolder {temp_dir} -ov -format UDZO {dmg_name}"
    if not run_command(create_cmd):
        return False
    
    # Clean up
    shutil.rmtree(temp_dir)
    
    print(f"DMG created successfully: {dmg_name}")
    return True

def create_dmg_with_create_dmg(temp_dir):
    """Create DMG using create-dmg tool."""
    print("Creating DMG with create-dmg...")
    
    dmg_name = "ActivityTracker.dmg"
    
    # Remove existing DMG
    if Path(dmg_name).exists():
        os.remove(dmg_name)
    
    # Create DMG with create-dmg
    create_cmd = [
        "create-dmg",
        "--volname=ActivityTracker",
        "--volicon=assets/icon.icns",
        "--background=temp_dmg/background.png",
        "--window-pos=200,120",
        "--window-size=600,400",
        "--icon-size=100",
        "--icon=ActivityTracker.app,175,120",
        "--hide-extension=ActivityTracker.app",
        "--app-drop-link=425,120",
        dmg_name,
        str(temp_dir)
    ]
    
    if not run_command(" ".join(create_cmd)):
        return False
    
    # Clean up
    shutil.rmtree(temp_dir)
    
    print(f"DMG created successfully: {dmg_name}")
    return True

def create_installer_script():
    """Create an installer script for the DMG."""
    print("Creating installer script...")
    
    script_content = '''#!/bin/bash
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
'''
    
    script_file = Path("install.sh")
    with open(script_file, 'w') as f:
        f.write(script_content)
    
    # Make script executable
    os.chmod(script_file, 0o755)
    
    return script_file

def main():
    """Main function for creating DMG."""
    print("Creating professional DMG installer...")
    
    # Check if app exists
    app_path = Path("dist/ActivityTracker.app")
    if not app_path.exists():
        print("Error: ActivityTracker.app not found. Please run build_macos_app.py first.")
        return False
    
    # Create DMG layout
    temp_dir = create_dmg_layout()
    if not temp_dir:
        return False
    
    # Create installer script
    installer_script = create_installer_script()
    
    # Copy installer script to temp directory
    shutil.copy(installer_script, temp_dir / "Install.command")
    
    # Try create-dmg first, fallback to hdiutil
    if run_command("which create-dmg"):
        success = create_dmg_with_create_dmg(temp_dir)
    else:
        print("create-dmg not found, using hdiutil...")
        success = create_dmg_with_hdiutil(temp_dir)
    
    # Clean up installer script
    installer_script.unlink()
    
    if success:
        print("\n" + "="*50)
        print("DMG CREATION COMPLETED SUCCESSFULLY!")
        print("="*50)
        print("Files created:")
        print("- ActivityTracker.dmg (Professional installer)")
        print("\nTo install:")
        print("1. Double-click ActivityTracker.dmg")
        print("2. Drag ActivityTracker.app to Applications folder")
        print("3. Run Install.command for automatic setup")
        print("\nNote: You may need to allow the app in Security & Privacy settings.")
    
    return success

if __name__ == "__main__":
    success = main()
    sys.exit(0 if success else 1)

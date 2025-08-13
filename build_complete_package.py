#!/usr/bin/env python3
"""
Complete Package Builder for Activity Tracker
Builds the entire application package with DMG installer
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

def check_dependencies():
    """Check and install required dependencies."""
    print("Checking dependencies...")
    
    # Check Python version
    if sys.version_info < (3, 8):
        print("Error: Python 3.8 or higher is required")
        return False
    
    # Install PyInstaller if not present
    try:
        import PyInstaller
        print("PyInstaller is already installed")
    except ImportError:
        print("Installing PyInstaller...")
        if not run_command("pip install --user pyinstaller"):
            return False
    
    # Install create-dmg if available
    if not run_command("which create-dmg"):
        print("Installing create-dmg...")
        if not run_command("brew install create-dmg"):
            print("Warning: create-dmg not available, will use hdiutil")
    
    return True

def create_icon():
    """Create application icon."""
    print("Creating application icon...")
    
    assets_dir = Path("assets")
    assets_dir.mkdir(exist_ok=True)
    
    # Create a simple icon using Python
    icon_script = '''
import os
from PIL import Image, ImageDraw, ImageFont

# Create a simple icon
size = 512
img = Image.new('RGBA', (size, size), (74, 144, 226, 255))
draw = ImageDraw.Draw(img)

# Draw a simple activity tracker icon
# Background circle
draw.ellipse([50, 50, size-50, size-50], fill=(255, 255, 255, 200))

# Activity bars
bar_width = 30
bar_spacing = 40
start_x = size//2 - (bar_width * 2 + bar_spacing * 1.5)
for i in range(4):
    x = start_x + i * (bar_width + bar_spacing)
    height = 100 + i * 50
    y = size//2 + 50 - height//2
    draw.rectangle([x, y, x + bar_width, y + height], fill=(74, 144, 226, 255))

# Save as PNG
img.save('assets/icon.png')

# Convert to ICNS (if iconutil is available)
if os.system('which iconutil') == 0:
    # Create iconset
    os.makedirs('assets/icon.iconset', exist_ok=True)
    
    # Generate different sizes
    sizes = [16, 32, 64, 128, 256, 512]
    for s in sizes:
        resized = img.resize((s, s), Image.Resampling.LANCZOS)
        resized.save(f'assets/icon.iconset/icon_{s}x{s}.png')
        if s <= 256:  # Also create @2x versions
            resized.save(f'assets/icon.iconset/icon_{s//2}x{s//2}@2x.png')
    
    # Create ICNS
    os.system('iconutil -c icns assets/icon.iconset -o assets/icon.icns')
    print("Icon created successfully")
else:
    print("iconutil not available, using PNG icon")
'''
    
    try:
        from PIL import Image, ImageDraw
        exec(icon_script)
        return True
    except ImportError:
        print("PIL not available, creating placeholder icon...")
        # Create a simple text-based icon
        icon_dir = assets_dir / "icon.iconset"
        icon_dir.mkdir(exist_ok=True)
        return True

def build_application():
    """Build the macOS application bundle."""
    print("Building macOS application...")
    
    # PyInstaller command
    pyinstaller_cmd = [
        "pyinstaller",
        "--onedir",
        "--windowed",
        "--name=ActivityTracker",
        "--icon=assets/icon.icns",
        "--add-data=config:config",
        "--add-data=requirements.txt:.",
        "--hidden-import=pynput.keyboard._darwin",
        "--hidden-import=pynput.mouse._darwin",
        "--hidden-import=psycopg2",
        "--hidden-import=dotenv",
        "--hidden-import=AppKit",
        "--hidden-import=Cocoa",
        "--clean",
        "simple_tracker.py"
    ]
    
    if not run_command(" ".join(pyinstaller_cmd)):
        return False
    
    return True

def sign_application():
    """Sign the application."""
    print("Signing application...")
    
    app_path = "dist/ActivityTracker.app"
    
    # Use certificate manager
    if not run_command(f"python certificate_manager.py sign {app_path}"):
        print("Warning: Application signing failed")
        return True  # Continue anyway
    
    return True

def create_dmg():
    """Create DMG installer."""
    print("Creating DMG installer...")
    
    if not run_command("python create_dmg.py"):
        return False
    
    return True

def create_installer_package():
    """Create a complete installer package."""
    print("Creating installer package...")
    
    # Create package directory
    package_dir = Path("ActivityTracker-Installer")
    if package_dir.exists():
        shutil.rmtree(package_dir)
    package_dir.mkdir()
    
    # Copy DMG
    dmg_file = Path("ActivityTracker.dmg")
    if dmg_file.exists():
        shutil.copy(dmg_file, package_dir)
    
    # Copy README
    readme_content = """# Activity Tracker - Installation Guide

## Quick Install
1. Double-click `ActivityTracker.dmg`
2. Drag `ActivityTracker.app` to your Applications folder
3. Run the app from Applications

## Manual Installation
If you prefer manual installation:
1. Extract the DMG file
2. Copy ActivityTracker.app to /Applications/
3. Run the Install.command script for automatic setup

## Security Note
Since this is a self-signed application, macOS may show a security warning.
To allow the app:
1. Go to System Preferences > Security & Privacy
2. Click "Open Anyway" for ActivityTracker
3. Or right-click the app and select "Open"

## Features
- Keystroke tracking
- Activity monitoring
- Database logging
- Background operation

## Support
For issues or questions, check the logs in ~/Library/Logs/ActivityTracker/
"""
    
    with open(package_dir / "README.txt", 'w') as f:
        f.write(readme_content)
    
    # Create version info
    version_info = {
        "version": "1.0.0",
        "build_date": subprocess.run("date", shell=True, capture_output=True, text=True).stdout.strip(),
        "python_version": sys.version,
        "platform": "macOS"
    }
    
    import json
    with open(package_dir / "version.json", 'w') as f:
        json.dump(version_info, f, indent=2)
    
    print(f"Installer package created: {package_dir}")
    return True

def main():
    """Main build process."""
    print("=" * 60)
    print("Activity Tracker - Complete Package Builder")
    print("=" * 60)
    
    # Check dependencies
    if not check_dependencies():
        print("Failed to check/install dependencies")
        return False
    
    # Create icon
    if not create_icon():
        print("Failed to create icon")
        return False
    
    # Build application
    if not build_application():
        print("Failed to build application")
        return False
    
    # Sign application
    if not sign_application():
        print("Warning: Application signing failed")
    
    # Create DMG
    if not create_dmg():
        print("Failed to create DMG")
        return False
    
    # Create installer package
    if not create_installer_package():
        print("Failed to create installer package")
        return False
    
    print("\n" + "=" * 60)
    print("BUILD COMPLETED SUCCESSFULLY!")
    print("=" * 60)
    print("\nFiles created:")
    print("- dist/ActivityTracker.app (Application bundle)")
    print("- ActivityTracker.dmg (DMG installer)")
    print("- ActivityTracker-Installer/ (Complete package)")
    print("\nInstallation:")
    print("1. Open ActivityTracker.dmg")
    print("2. Drag ActivityTracker.app to Applications")
    print("3. Run the app from Applications folder")
    print("\nNote: You may need to allow the app in Security & Privacy settings.")
    
    return True

if __name__ == "__main__":
    success = main()
    sys.exit(0 if success else 1)

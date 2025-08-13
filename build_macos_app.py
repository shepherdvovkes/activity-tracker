#!/usr/bin/env python3
"""
Build script for creating macOS application bundle and DMG installer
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

def install_dependencies():
    """Install required dependencies for building."""
    print("Installing build dependencies...")
    
    # Install PyInstaller
    if not run_command("pip install pyinstaller"):
        return False
    
    # Install create-dmg for DMG creation
    if not run_command("brew install create-dmg"):
        print("Warning: create-dmg not installed via brew, will use alternative method")
    
    return True

def create_app_bundle():
    """Create macOS application bundle using PyInstaller."""
    print("Creating macOS application bundle...")
    
    # PyInstaller command for creating app bundle
    pyinstaller_cmd = [
        "pyinstaller",
        "--onefile",
        "--windowed",  # No console window
        "--name=ActivityTracker",
        "--icon=assets/icon.icns",  # We'll create this
        "--add-data=config:config",
        "--add-data=requirements.txt:.",
        "--hidden-import=pynput.keyboard._darwin",
        "--hidden-import=pynput.mouse._darwin",
        "--hidden-import=psycopg2",
        "--hidden-import=dotenv",
        "simple_tracker.py"
    ]
    
    if not run_command(" ".join(pyinstaller_cmd)):
        return False
    
    return True

def create_icon():
    """Create application icon."""
    print("Creating application icon...")
    
    # Create assets directory
    assets_dir = Path("assets")
    assets_dir.mkdir(exist_ok=True)
    
    # Create a simple icon using iconutil (if available)
    icon_dir = assets_dir / "icon.iconset"
    icon_dir.mkdir(exist_ok=True)
    
    # For now, we'll create a placeholder icon
    # In a real scenario, you'd need proper icon files
    print("Note: Please add proper icon files to assets/icon.iconset/")
    print("Icon sizes needed: 16x16, 32x32, 64x64, 128x128, 256x256, 512x512")
    
    return True

def create_dmg():
    """Create DMG installer."""
    print("Creating DMG installer...")
    
    app_path = "dist/ActivityTracker.app"
    dmg_name = "ActivityTracker.dmg"
    
    # Check if create-dmg is available
    if run_command("which create-dmg"):
        # Use create-dmg
        create_dmg_cmd = [
            "create-dmg",
            "--volname=ActivityTracker",
            f"--volicon=assets/icon.icns",
            "--window-pos=200,120",
            "--window-size=600,400",
            "--icon-size=100",
            "--icon=ActivityTracker.app,175,120",
            "--hide-extension=ActivityTracker.app",
            "--app-drop-link=425,120",
            f"{dmg_name}",
            f"{app_path}"
        ]
        
        if not run_command(" ".join(create_dmg_cmd)):
            return False
    else:
        # Alternative method using hdiutil
        print("Using hdiutil to create DMG...")
        
        # Create a temporary directory for DMG contents
        temp_dmg_dir = Path("temp_dmg")
        temp_dmg_dir.mkdir(exist_ok=True)
        
        # Copy app to temp directory
        shutil.copytree(app_path, temp_dmg_dir / "ActivityTracker.app", dirs_exist_ok=True)
        
        # Create DMG
        if not run_command(f"hdiutil create -volname 'ActivityTracker' -srcfolder {temp_dmg_dir} -ov -format UDZO {dmg_name}"):
            return False
        
        # Clean up
        shutil.rmtree(temp_dmg_dir)
    
    print(f"DMG created successfully: {dmg_name}")
    return True

def sign_app():
    """Sign the application using existing or self-signed certificate."""
    print("Signing application...")
    
    app_path = "dist/ActivityTracker.app"
    
    # Check for existing certificates
    print("Checking for available certificates...")
    result = subprocess.run("security find-identity -v -p codesigning", shell=True, capture_output=True, text=True)
    
    if result.returncode == 0 and result.stdout.strip():
        print("Found certificates:")
        print(result.stdout)
        
        # Try to use the first available certificate
        lines = result.stdout.strip().split('\n')
        for line in lines:
            if line.strip() and ')' in line:
                # Extract certificate hash
                cert_hash = line.split(')')[0].strip()
                print(f"Using certificate: {cert_hash}")
                
                # Sign the app with the found certificate
                sign_cmd = f"codesign --force --deep --sign '{cert_hash}' '{app_path}'"
                if run_command(sign_cmd):
                    print("Application signed successfully with existing certificate")
                    return True
                else:
                    print("Failed to sign with existing certificate, trying self-signed...")
                    break
    else:
        print("No existing certificates found, creating self-signed certificate...")
    
    # Create self-signed certificate if no existing ones
    return create_self_signed_certificate(app_path)

def create_self_signed_certificate(app_path):
    """Create a self-signed certificate for code signing."""
    print("Creating self-signed certificate...")
    
    # Create certificate directory
    cert_dir = Path("certificates")
    cert_dir.mkdir(exist_ok=True)
    
    # Generate self-signed certificate
    cert_name = "ActivityTrackerDeveloper"
    keychain_name = "login.keychain"
    
    # Create certificate
    cert_cmd = f"""
    security create-certificate -c "ActivityTracker Developer" -k {keychain_name} {cert_name}
    """
    
    if not run_command(cert_cmd):
        print("Failed to create certificate, trying alternative method...")
        
        # Alternative method using openssl
        if create_openssl_certificate():
            # Import the certificate
            import_cmd = f"security import certificates/activity_tracker.p12 -k {keychain_name} -P '' -T /usr/bin/codesign"
            if run_command(import_cmd):
                # Sign with the imported certificate
                sign_cmd = f"codesign --force --deep --sign 'ActivityTracker Developer' '{app_path}'"
                if run_command(sign_cmd):
                    print("Application signed successfully with self-signed certificate")
                    return True
    
    print("Warning: Failed to create self-signed certificate")
    print("App will be unsigned. Users may need to allow it in Security & Privacy settings.")
    return True

def create_openssl_certificate():
    """Create certificate using OpenSSL."""
    print("Creating certificate using OpenSSL...")
    
    cert_dir = Path("certificates")
    cert_dir.mkdir(exist_ok=True)
    
    # Generate private key
    key_cmd = "openssl genrsa -out certificates/activity_tracker.key 2048"
    if not run_command(key_cmd):
        return False
    
    # Create certificate signing request
    csr_cmd = """openssl req -new -key certificates/activity_tracker.key -out certificates/activity_tracker.csr -subj "/C=US/ST=State/L=City/O=ActivityTracker/OU=Development/CN=ActivityTracker Developer/emailAddress=developer@activitytracker.local""""
    if not run_command(csr_cmd):
        return False
    
    # Create self-signed certificate
    cert_cmd = "openssl x509 -req -days 365 -in certificates/activity_tracker.csr -signkey certificates/activity_tracker.key -out certificates/activity_tracker.crt"
    if not run_command(cert_cmd):
        return False
    
    # Convert to PKCS12 format
    p12_cmd = "openssl pkcs12 -export -out certificates/activity_tracker.p12 -inkey certificates/activity_tracker.key -in certificates/activity_tracker.crt -name 'ActivityTracker Developer' -passout pass:"
    if not run_command(p12_cmd):
        return False
    
    return True

def main():
    """Main build process."""
    print("Starting macOS application build process...")
    
    # Install dependencies
    if not install_dependencies():
        print("Failed to install dependencies")
        return False
    
    # Create icon
    if not create_icon():
        print("Failed to create icon")
        return False
    
    # Create app bundle
    if not create_app_bundle():
        print("Failed to create app bundle")
        return False
    
    # Sign app (optional)
    if not sign_app():
        print("Warning: App signing failed")
    
    # Create DMG
    if not create_dmg():
        print("Failed to create DMG")
        return False
    
    print("Build completed successfully!")
    print("Files created:")
    print("- dist/ActivityTracker.app (Application bundle)")
    print("- ActivityTracker.dmg (Installer)")
    
    return True

if __name__ == "__main__":
    success = main()
    sys.exit(0 if success else 1)

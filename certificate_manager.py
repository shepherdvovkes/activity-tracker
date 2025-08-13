#!/usr/bin/env python3
"""
Certificate Manager for Activity Tracker
Handles creation and management of code signing certificates
"""

import os
import sys
import subprocess
from pathlib import Path

def run_command(command, capture_output=True):
    """Run a shell command and return the result."""
    print(f"Running: {command}")
    result = subprocess.run(command, shell=True, capture_output=capture_output, text=True)
    if result.returncode != 0:
        print(f"Error: {result.stderr}")
        return False, result.stderr
    return True, result.stdout

def list_certificates():
    """List all available code signing certificates."""
    print("Available code signing certificates:")
    print("=" * 50)
    
    success, output = run_command("security find-identity -v -p codesigning")
    if success:
        if output.strip():
            print(output)
        else:
            print("No certificates found.")
    else:
        print("Failed to list certificates.")
    
    return success

def create_developer_certificate():
    """Create a developer certificate using Keychain Access."""
    print("Creating developer certificate...")
    
    cert_name = "ActivityTrackerDeveloper"
    keychain = "login.keychain"
    
    # Check if certificate already exists
    check_cmd = f"security find-certificate -c '{cert_name}' -k {keychain}"
    success, _ = run_command(check_cmd)
    if success:
        print(f"Certificate '{cert_name}' already exists.")
        return True
    
    # Create certificate using security command
    create_cmd = f"""
    security create-certificate \
        -c "ActivityTracker Developer" \
        -k {keychain} \
        -u C \
        -Z SHA256 \
        -y 365 \
        {cert_name}
    """
    
    success, output = run_command(create_cmd)
    if success:
        print(f"Certificate '{cert_name}' created successfully.")
        return True
    else:
        print("Failed to create certificate using security command.")
        return False

def create_openssl_certificate():
    """Create certificate using OpenSSL."""
    print("Creating certificate using OpenSSL...")
    
    cert_dir = Path("certificates")
    cert_dir.mkdir(exist_ok=True)
    
    # Generate private key
    print("Generating private key...")
    success, _ = run_command("openssl genrsa -out certificates/activity_tracker.key 2048")
    if not success:
        return False
    
    # Create certificate signing request
    print("Creating certificate signing request...")
    csr_cmd = """openssl req -new -key certificates/activity_tracker.key -out certificates/activity_tracker.csr -subj "/C=US/ST=State/L=City/O=ActivityTracker/OU=Development/CN=ActivityTracker Developer/emailAddress=developer@activitytracker.local\""""
    success, _ = run_command(csr_cmd)
    if not success:
        return False
    
    # Create self-signed certificate
    print("Creating self-signed certificate...")
    cert_cmd = "openssl x509 -req -days 365 -in certificates/activity_tracker.csr -signkey certificates/activity_tracker.key -out certificates/activity_tracker.crt"
    success, _ = run_command(cert_cmd)
    if not success:
        return False
    
    # Convert to PKCS12 format
    print("Converting to PKCS12 format...")
    p12_cmd = "openssl pkcs12 -export -out certificates/activity_tracker.p12 -inkey certificates/activity_tracker.key -in certificates/activity_tracker.crt -name 'ActivityTracker Developer' -passout pass:"
    success, _ = run_command(p12_cmd)
    if not success:
        return False
    
    # Import to keychain
    print("Importing certificate to keychain...")
    import_cmd = "security import certificates/activity_tracker.p12 -k login.keychain -P '' -T /usr/bin/codesign"
    success, _ = run_command(import_cmd)
    if success:
        print("Certificate imported successfully.")
        return True
    else:
        print("Failed to import certificate to keychain.")
        return False

def sign_application(app_path):
    """Sign an application with available certificate."""
    print(f"Signing application: {app_path}")
    
    # Check for available certificates
    success, output = run_command("security find-identity -v -p codesigning")
    if not success or not output.strip():
        print("No certificates available for signing.")
        return False
    
    # Try to find ActivityTracker certificate first
    lines = output.strip().split('\n')
    cert_hash = None
    
    for line in lines:
        if 'ActivityTracker' in line and ')' in line:
            cert_hash = line.split(')')[0].strip()
            print(f"Found ActivityTracker certificate: {cert_hash}")
            break
    
    # If no ActivityTracker certificate, use the first available
    if not cert_hash and lines:
        for line in lines:
            if line.strip() and ')' in line:
                cert_hash = line.split(')')[0].strip()
                print(f"Using certificate: {cert_hash}")
                break
    
    if cert_hash:
        # Sign the application
        sign_cmd = f"codesign --force --deep --sign '{cert_hash}' '{app_path}'"
        success, _ = run_command(sign_cmd)
        if success:
            print("Application signed successfully.")
            return True
        else:
            print("Failed to sign application.")
            return False
    else:
        print("No suitable certificate found.")
        return False

def verify_signature(app_path):
    """Verify application signature."""
    print(f"Verifying signature for: {app_path}")
    
    verify_cmd = f"codesign --verify --verbose '{app_path}'"
    success, output = run_command(verify_cmd)
    
    if success:
        print("Signature verification successful.")
        print(output)
        return True
    else:
        print("Signature verification failed.")
        print(output)
        return False

def main():
    """Main function for certificate management."""
    if len(sys.argv) < 2:
        print("Usage:")
        print("  python certificate_manager.py list                    - List certificates")
        print("  python certificate_manager.py create                  - Create developer certificate")
        print("  python certificate_manager.py create-openssl          - Create certificate using OpenSSL")
        print("  python certificate_manager.py sign <app_path>         - Sign application")
        print("  python certificate_manager.py verify <app_path>       - Verify application signature")
        return
    
    command = sys.argv[1]
    
    if command == "list":
        list_certificates()
    elif command == "create":
        create_developer_certificate()
    elif command == "create-openssl":
        create_openssl_certificate()
    elif command == "sign":
        if len(sys.argv) < 3:
            print("Please provide app path for signing.")
            return
        sign_application(sys.argv[2])
    elif command == "verify":
        if len(sys.argv) < 3:
            print("Please provide app path for verification.")
            return
        verify_signature(sys.argv[2])
    else:
        print(f"Unknown command: {command}")

if __name__ == "__main__":
    main()

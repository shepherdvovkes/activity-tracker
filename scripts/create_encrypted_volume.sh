#!/bin/bash

# =============================================================================
# Create Encrypted Volume Script for Activity Tracker
# =============================================================================
# This script creates an AES-256 encrypted disk image for PostgreSQL data storage
# The disk image is mounted as a volume and used by Docker for data persistence

set -e  # Exit on any error

# =============================================================================
# CONFIGURATION
# =============================================================================

# Load environment variables
if [ -f .env ]; then
    export $(cat .env | grep -v '^#' | xargs)
else
    echo "Error: .env file not found. Please create it from env.example first."
    exit 1
fi

# Configuration variables
VOLUME_NAME="activity_data"
VOLUME_SIZE="50g"  # 50GB disk image (increased for larger dataset)
MOUNT_POINT="/Volumes/${VOLUME_NAME}"
DISK_IMAGE_PATH="./encrypted_volumes/${VOLUME_NAME}.dmg"
ENCRYPTION_PASSWORD="${VOLUME_ENCRYPTION_PASSWORD}"
# External disk path for actual data storage
EXTERNAL_DISK_PATH="/Volumes/DATA GOD/activity_tracker"

# =============================================================================
# VALIDATION
# =============================================================================

echo "=== Activity Tracker - Encrypted Volume Creation ==="
echo ""

# Check if running on macOS
if [[ "$OSTYPE" != "darwin"* ]]; then
    echo "Error: This script is designed for macOS only."
    exit 1
fi

# Check if password is set
if [ -z "$ENCRYPTION_PASSWORD" ]; then
    echo "Error: VOLUME_ENCRYPTION_PASSWORD not set in .env file."
    exit 1
fi

# Check if disk image already exists
if [ -f "$DISK_IMAGE_PATH" ]; then
    echo "Warning: Disk image already exists at $DISK_IMAGE_PATH"
    read -p "Do you want to recreate it? (y/N): " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        echo "Operation cancelled."
        exit 0
    fi
    
    # Unmount if currently mounted
    if mount | grep -q "$MOUNT_POINT"; then
        echo "Unmounting existing volume..."
        hdiutil detach "$MOUNT_POINT" 2>/dev/null || true
    fi
    
    # Remove existing disk image
    echo "Removing existing disk image..."
    rm -f "$DISK_IMAGE_PATH"
fi

# =============================================================================
# CREATE ENCRYPTED DISK IMAGE
# =============================================================================

echo "Creating encrypted disk image..."
echo "  Size: $VOLUME_SIZE"
echo "  Path: $DISK_IMAGE_PATH"
echo "  Encryption: AES-256"
echo ""

# Create directory for encrypted volumes
mkdir -p "$(dirname "$DISK_IMAGE_PATH")"

# Create the encrypted disk image
echo "Creating disk image (this may take a moment)..."
hdiutil create \
    -size "$VOLUME_SIZE" \
    -encryption AES-256 \
    -stdinpass \
    -format UDIF \
    -volname "$VOLUME_NAME" \
    -attach \
    "$DISK_IMAGE_PATH" <<< "$ENCRYPTION_PASSWORD"

# Verify the disk image was created and mounted
if [ ! -d "$MOUNT_POINT" ]; then
    echo "Error: Failed to create or mount disk image."
    exit 1
fi

echo "Disk image created and mounted successfully!"
echo "  Mount point: $MOUNT_POINT"
echo ""

# =============================================================================
# SETUP VOLUME PERMISSIONS
# =============================================================================

echo "Setting up volume permissions..."

# Create PostgreSQL data directory with proper permissions
mkdir -p "$MOUNT_POINT/postgresql_data"
chmod 700 "$MOUNT_POINT/postgresql_data"

# Set ownership (adjust user/group as needed)
# Note: Docker will run as postgres user inside container
sudo chown -R 999:999 "$MOUNT_POINT/postgresql_data" 2>/dev/null || true

echo "Volume permissions configured."
echo ""

# =============================================================================
# CREATE MOUNT SCRIPT
# =============================================================================

echo "Creating mount script..."

cat > "scripts/mount_volume.sh" << 'EOF'
#!/bin/bash

# =============================================================================
# Mount Encrypted Volume Script
# =============================================================================
# This script mounts the encrypted disk image for PostgreSQL data storage

set -e

# Load environment variables
if [ -f .env ]; then
    export $(cat .env | grep -v '^#' | xargs)
else
    echo "Error: .env file not found."
    exit 1
fi

VOLUME_NAME="activity_data"
MOUNT_POINT="/Volumes/${VOLUME_NAME}"
DISK_IMAGE_PATH="./encrypted_volumes/${VOLUME_NAME}.dmg"
ENCRYPTION_PASSWORD="${VOLUME_ENCRYPTION_PASSWORD}"

# Check if already mounted
if mount | grep -q "$MOUNT_POINT"; then
    echo "Volume is already mounted at $MOUNT_POINT"
    exit 0
fi

# Check if disk image exists
if [ ! -f "$DISK_IMAGE_PATH" ]; then
    echo "Error: Disk image not found at $DISK_IMAGE_PATH"
    echo "Run create_encrypted_volume.sh first."
    exit 1
fi

echo "Mounting encrypted volume..."
hdiutil attach \
    -stdinpass \
    "$DISK_IMAGE_PATH" <<< "$ENCRYPTION_PASSWORD"

echo "Volume mounted successfully at $MOUNT_POINT"
EOF

chmod +x "scripts/mount_volume.sh"

# =============================================================================
# CREATE UNMOUNT SCRIPT
# =============================================================================

echo "Creating unmount script..."

cat > "scripts/unmount_volume.sh" << 'EOF'
#!/bin/bash

# =============================================================================
# Unmount Encrypted Volume Script
# =============================================================================
# This script unmounts the encrypted disk image

set -e

VOLUME_NAME="activity_data"
MOUNT_POINT="/Volumes/${VOLUME_NAME}"

# Check if mounted
if ! mount | grep -q "$MOUNT_POINT"; then
    echo "Volume is not mounted."
    exit 0
fi

echo "Unmounting encrypted volume..."
hdiutil detach "$MOUNT_POINT"

echo "Volume unmounted successfully."
EOF

chmod +x "scripts/unmount_volume.sh"

# =============================================================================
# CREATE VOLUME STATUS SCRIPT
# =============================================================================

echo "Creating volume status script..."

cat > "scripts/volume_status.sh" << 'EOF'
#!/bin/bash

# =============================================================================
# Volume Status Script
# =============================================================================
# This script shows the status of the encrypted volume

VOLUME_NAME="activity_data"
MOUNT_POINT="/Volumes/${VOLUME_NAME}"
DISK_IMAGE_PATH="./encrypted_volumes/${VOLUME_NAME}.dmg"

echo "=== Encrypted Volume Status ==="
echo ""

# Check disk image
if [ -f "$DISK_IMAGE_PATH" ]; then
    echo "✓ Disk image exists: $DISK_IMAGE_PATH"
    ls -lh "$DISK_IMAGE_PATH"
else
    echo "✗ Disk image not found: $DISK_IMAGE_PATH"
fi

echo ""

# Check mount status
if mount | grep -q "$MOUNT_POINT"; then
    echo "✓ Volume is mounted at: $MOUNT_POINT"
    df -h "$MOUNT_POINT"
else
    echo "✗ Volume is not mounted"
fi

echo ""

# Check PostgreSQL data directory
if [ -d "$MOUNT_POINT/postgresql_data" ]; then
    echo "✓ PostgreSQL data directory exists"
    ls -la "$MOUNT_POINT/postgresql_data"
else
    echo "✗ PostgreSQL data directory not found"
fi
EOF

chmod +x "scripts/volume_status.sh"

# =============================================================================
# FINAL SETUP
# =============================================================================

echo "=== Setup Complete ==="
echo ""
echo "Encrypted volume created successfully!"
echo ""
echo "Next steps:"
echo "1. Start the database: docker-compose up -d"
echo "2. Start the agent: python advanced_tracker.py"
echo ""
echo "Useful commands:"
echo "  Mount volume:   ./scripts/mount_volume.sh"
echo "  Unmount volume: ./scripts/unmount_volume.sh"
echo "  Check status:   ./scripts/volume_status.sh"
echo ""
echo "Security notes:"
echo "- The disk image is encrypted with AES-256"
echo "- Store the encryption password securely"
echo "- Unmount the volume when not in use"
echo ""

# Show current status
echo "Current volume status:"
./scripts/volume_status.sh

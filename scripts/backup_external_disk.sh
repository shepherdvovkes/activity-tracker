#!/bin/bash

# =============================================================================
# Backup Script for External Disk Activity Tracker Data
# =============================================================================

set -e

# Load environment variables (handle paths with spaces)
if [ -f .env ]; then
    # Source the .env file to handle paths with spaces properly
    set -a
    source .env
    set +a
fi

# Configuration
BACKUP_PATH="${BACKUP_PATH:-/Volumes/DATA GOD/activity_tracker/backups}"
BACKUP_RETENTION_DAYS="${BACKUP_RETENTION_DAYS:-30}"
TIMESTAMP=$(date +%Y%m%d_%H%M%S)
BACKUP_FILE="activity_tracker_backup_${TIMESTAMP}.sql.gz"

echo "=== Activity Tracker External Disk Backup ==="
echo "Timestamp: $(date)"
echo "Backup file: $BACKUP_FILE"
echo ""

# Check if database is running
if ! docker ps | grep -q "activity_tracker_local_db"; then
    echo "Error: Database container is not running."
    echo "Please start the system first: ./scripts/start_system.sh"
    exit 1
fi

# Create backup
echo "Creating database backup..."
docker exec activity_tracker_local_db pg_dump -U activity_user activity_tracker | \
    gzip > "${BACKUP_PATH}/${BACKUP_FILE}"

# Check backup size
BACKUP_SIZE=$(du -h "${BACKUP_PATH}/${BACKUP_FILE}" | cut -f1)
echo "Backup created successfully: ${BACKUP_FILE} (${BACKUP_SIZE})"

# Clean old backups
echo "Cleaning old backups (older than ${BACKUP_RETENTION_DAYS} days)..."
find "${BACKUP_PATH}" -name "activity_tracker_backup_*.sql.gz" -mtime +${BACKUP_RETENTION_DAYS} -delete

echo "Backup completed successfully!"

#!/bin/bash

# =============================================================================
# External Disk Monitoring Script
# =============================================================================

# Load environment variables (handle paths with spaces)
if [ -f .env ]; then
    # Source the .env file to handle paths with spaces properly
    set -a
    source .env
    set +a
fi

EXTERNAL_DISK_PATH="${EXTERNAL_DISK_PATH:-/Volumes/DATA GOD/activity_tracker}"

echo "=== External Disk Status ==="
echo "Timestamp: $(date)"
echo ""

# Check if disk is mounted
if [ ! -d "$EXTERNAL_DISK_PATH" ]; then
    echo "❌ ERROR: External disk is not mounted!"
    echo "   Expected path: $EXTERNAL_DISK_PATH"
    exit 1
fi

echo "✅ External disk is mounted"

# Check disk space
echo ""
echo "📊 Disk Space Usage:"
df -h "/Volumes/DATA GOD" | tail -1 | awk '{
    printf "   Total: %s\n", $2
    printf "   Used: %s (%s)\n", $3, $5
    printf "   Available: %s\n", $4
}'

# Check directory structure
echo ""
echo "📁 Directory Structure:"
for dir in "postgresql/data" "postgresql/log" "backups"; do
    full_path="${EXTERNAL_DISK_PATH}/${dir}"
    if [ -d "$full_path" ]; then
        size=$(du -sh "$full_path" 2>/dev/null | cut -f1)
        echo "   ✅ $dir: $size"
    else
        echo "   ❌ $dir: Missing"
    fi
done

# Check database data size
echo ""
echo "🗄️ Database Data Size:"
DB_DATA_PATH="${EXTERNAL_DISK_PATH}/postgresql/data"
if [ -d "$DB_DATA_PATH" ]; then
    DB_SIZE=$(du -sh "$DB_DATA_PATH" 2>/dev/null | cut -f1)
    echo "   Database data: $DB_SIZE"
else
    echo "   Database data: Not initialized"
fi

# Check recent backups
echo ""
echo "💾 Recent Backups:"
BACKUP_PATH="${EXTERNAL_DISK_PATH}/backups"
if [ -d "$BACKUP_PATH" ]; then
    BACKUP_COUNT=$(find "$BACKUP_PATH" -name "*.sql.gz" | wc -l)
    echo "   Total backups: $BACKUP_COUNT"
    
    if [ $BACKUP_COUNT -gt 0 ]; then
        echo "   Latest backup:"
        ls -lh "$BACKUP_PATH"/*.sql.gz | tail -1 | awk '{
            printf "     %s (%s) - %s\n", $9, $5, $6" "$7" "$8
        }'
    fi
else
    echo "   No backups found"
fi

echo ""
echo "✅ External disk monitoring completed"

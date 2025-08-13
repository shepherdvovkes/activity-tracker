#!/bin/bash

# =============================================================================
# Activity Tracker Status Check Script
# =============================================================================
# This script checks the status of all components of the activity tracking system

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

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

echo "=== Activity Tracker System Status ==="
echo "Timestamp: $(date)"
echo ""

# Check if database container is running
print_status "Checking database container..."
if docker ps --format "table {{.Names}}" | grep -q "activity_tracker_local_db"; then
    print_success "Database container is running"
else
    print_error "Database container is not running"
fi

# Check if agent process is running
print_status "Checking activity tracker agent..."
if pgrep -f "simple_tracker.py" > /dev/null; then
    AGENT_PID=$(pgrep -f "simple_tracker.py")
    print_success "Activity tracker agent is running (PID: $AGENT_PID)"
else
    print_error "Activity tracker agent is not running"
fi

# Check external disk
print_status "Checking external disk..."
if [ -d "/Volumes/DATA GOD/activity_tracker" ]; then
    available_space=$(df -h "/Volumes/DATA GOD" | tail -1 | awk '{print $4}')
    print_success "External disk is available (Free space: $available_space)"
else
    print_error "External disk is not mounted"
fi

# Check database connectivity
print_status "Checking database connectivity..."
if docker exec activity_tracker_local_db pg_isready -U activity_user -d activity_tracker &> /dev/null; then
    print_success "Database is accessible"
else
    print_error "Database is not accessible"
fi

# Check recent data
print_status "Checking recent data..."
KEYSTROKE_COUNT=$(docker exec activity_tracker_local_db psql -U activity_user -d activity_tracker -t -c "SELECT COUNT(*) FROM keystroke_log;" 2>/dev/null | tr -d ' ')
SYSTEM_EVENTS_COUNT=$(docker exec activity_tracker_local_db psql -U activity_user -d activity_tracker -t -c "SELECT COUNT(*) FROM system_events;" 2>/dev/null | tr -d ' ')

if [ "$KEYSTROKE_COUNT" -gt 0 ]; then
    print_success "Keystroke data: $KEYSTROKE_COUNT records"
else
    print_warning "No keystroke data recorded"
fi

if [ "$SYSTEM_EVENTS_COUNT" -gt 0 ]; then
    print_success "System events: $SYSTEM_EVENTS_COUNT records"
else
    print_warning "No system events recorded"
fi

# Check logs
print_status "Checking log files..."
if [ -f "logs/app.log" ]; then
    LOG_SIZE=$(du -h logs/app.log | cut -f1)
    print_success "Log file exists (Size: $LOG_SIZE)"
else
    print_warning "Log file not found"
fi

echo ""
echo "=== System Summary ==="
echo ""

# Show recent log entries
if [ -f "logs/app.log" ]; then
    echo "Recent log entries:"
    tail -5 logs/app.log | sed 's/^/  /'
    echo ""
fi

# Show recent database entries
echo "Recent database entries:"
echo "  Keystroke logs: $KEYSTROKE_COUNT"
echo "  System events: $SYSTEM_EVENTS_COUNT"

# Show system uptime
if [ "$SYSTEM_EVENTS_COUNT" -gt 0 ]; then
    LATEST_UPTIME=$(docker exec activity_tracker_local_db psql -U activity_user -d activity_tracker -t -c "SELECT event_data FROM system_events ORDER BY timestamp DESC LIMIT 1;" 2>/dev/null | tr -d ' ')
    echo "  Latest uptime: $LATEST_UPTIME"
fi

echo ""
print_success "Status check completed!"

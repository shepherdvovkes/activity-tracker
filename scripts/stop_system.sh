#!/bin/bash

# =============================================================================
# Activity Tracker System Stop Script
# =============================================================================
# This script gracefully stops the activity tracking system
# including the agent, database, and volume unmounting

set -e  # Exit on any error

# =============================================================================
# CONFIGURATION
# =============================================================================

# Load environment variables
if [ -f .env ]; then
    export $(cat .env | grep -v '^#' | xargs)
else
    echo "Error: .env file not found."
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

stop_agent() {
    print_status "Stopping activity tracking agent..."
    
    # Check if agent PID file exists
    if [ -f .agent.pid ]; then
        AGENT_PID=$(cat .agent.pid)
        
        # Check if process is still running
        if kill -0 $AGENT_PID 2>/dev/null; then
            print_status "Sending SIGTERM to agent (PID: $AGENT_PID)..."
            kill -TERM $AGENT_PID
            
            # Wait for graceful shutdown
            for i in {1..10}; do
                if ! kill -0 $AGENT_PID 2>/dev/null; then
                    print_success "Agent stopped gracefully"
                    rm -f .agent.pid
                    return 0
                fi
                sleep 1
            done
            
            # Force kill if still running
            print_warning "Agent not responding to SIGTERM, sending SIGKILL..."
            kill -KILL $AGENT_PID
            sleep 1
            
            if ! kill -0 $AGENT_PID 2>/dev/null; then
                print_success "Agent stopped"
                rm -f .agent.pid
            else
                print_error "Failed to stop agent"
                return 1
            fi
        else
            print_warning "Agent process not running (PID: $AGENT_PID)"
            rm -f .agent.pid
        fi
    else
        # Try to find agent process by name
        AGENT_PIDS=$(pgrep -f "advanced_tracker.py" 2>/dev/null || true)
        
        if [ -n "$AGENT_PIDS" ]; then
            print_status "Found agent processes: $AGENT_PIDS"
            for pid in $AGENT_PIDS; do
                kill -TERM $pid 2>/dev/null || true
            done
            
            # Wait for processes to stop
            sleep 3
            
            # Force kill any remaining processes
            AGENT_PIDS=$(pgrep -f "advanced_tracker.py" 2>/dev/null || true)
            if [ -n "$AGENT_PIDS" ]; then
                print_warning "Force killing remaining agent processes..."
                for pid in $AGENT_PIDS; do
                    kill -KILL $pid 2>/dev/null || true
                done
            fi
            
            print_success "Agent processes stopped"
        else
            print_success "No agent processes found"
        fi
    fi
}

stop_database() {
    print_status "Stopping PostgreSQL database..."
    
    # Check if database container is running
    if docker ps --format "table {{.Names}}" | grep -q "activity_tracker_local_db"; then
        print_status "Stopping database container..."
        
        # Stop the container gracefully
        if docker-compose stop local-db; then
            print_success "Database stopped successfully"
        else
            print_error "Failed to stop database"
            return 1
        fi
    else
        print_success "Database container not running"
    fi
}

unmount_volume() {
    print_status "Unmounting encrypted volume..."
    
    # Check if volume is mounted
    if mount | grep -q "/Volumes/activity_data"; then
        print_status "Unmounting encrypted volume..."
        
        if ./scripts/unmount_volume.sh; then
            print_success "Encrypted volume unmounted successfully"
        else
            print_error "Failed to unmount encrypted volume"
            return 1
        fi
    else
        print_success "Encrypted volume not mounted"
    fi
}

cleanup_temp_files() {
    print_status "Cleaning up temporary files..."
    
    # Remove PID file if it exists
    if [ -f .agent.pid ]; then
        rm -f .agent.pid
        print_success "Removed agent PID file"
    fi
    
    # Clean up any temporary files
    find . -name "*.tmp" -delete 2>/dev/null || true
    find . -name "*.temp" -delete 2>/dev/null || true
    
    print_success "Temporary files cleaned up"
}

show_final_status() {
    print_status "Final system status:"
    echo ""
    
    # Check volume status
    if mount | grep -q "/Volumes/activity_data"; then
        echo -e "  ${YELLOW}⚠${NC} Encrypted volume: Still mounted"
    else
        echo -e "  ${GREEN}✓${NC} Encrypted volume: Unmounted"
    fi
    
    # Check database status
    if docker ps --format "table {{.Names}}" | grep -q "activity_tracker_local_db"; then
        echo -e "  ${YELLOW}⚠${NC} Database: Still running"
    else
        echo -e "  ${GREEN}✓${NC} Database: Stopped"
    fi
    
    # Check agent status
    if pgrep -f "advanced_tracker.py" > /dev/null; then
        echo -e "  ${YELLOW}⚠${NC} Agent: Still running"
    else
        echo -e "  ${GREEN}✓${NC} Agent: Stopped"
    fi
    
    echo ""
}

# =============================================================================
# MAIN EXECUTION
# =============================================================================

main() {
    echo "=== Activity Tracker System Shutdown ==="
    echo "Timestamp: $(date)"
    echo ""
    
    # Stop components in reverse order
    stop_agent
    stop_database
    unmount_volume
    cleanup_temp_files
    
    # Show final status
    echo ""
    show_final_status
    
    print_success "Activity tracking system stopped successfully!"
    echo ""
    echo "To restart the system:"
    echo "  ./scripts/start_system.sh"
    echo ""
}

# =============================================================================
# SCRIPT EXECUTION
# =============================================================================

# Check if script is being sourced
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    main "$@"
fi



#!/bin/bash

# =============================================================================
# Activity Tracker System Startup Script
# =============================================================================
# This script orchestrates the complete startup of the activity tracking system
# including encrypted volume mounting, database startup, and agent launch

set -e  # Exit on any error

# =============================================================================
# CONFIGURATION
# =============================================================================

# Load environment variables (handle paths with spaces)
if [ -f .env ]; then
    # Source the .env file to handle paths with spaces properly
    set -a
    source .env
    set +a
else
    echo "Error: .env file not found. Please create it from env.example first."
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

check_prerequisites() {
    print_status "Checking system prerequisites..."
    
    # Check if running on macOS
    if [[ "$OSTYPE" != "darwin"* ]]; then
        print_error "This script is designed for macOS only."
        exit 1
    fi
    
    # Check if Docker is installed and running
    if ! command -v docker &> /dev/null; then
        print_error "Docker is not installed. Please install Docker Desktop first."
        exit 1
    fi
    
    if ! docker info &> /dev/null; then
        print_error "Docker is not running. Please start Docker Desktop first."
        exit 1
    fi
    
    # Check if Python is installed
    if ! command -v python3 &> /dev/null; then
        print_error "Python 3 is not installed. Please install Python 3.8+ first."
        exit 1
    fi
    
    # Check Python version
    python_version=$(python3 -c 'import sys; print(".".join(map(str, sys.version_info[:2])))')
    required_version="3.8"
    
    if [ "$(printf '%s\n' "$required_version" "$python_version" | sort -V | head -n1)" != "$required_version" ]; then
        print_error "Python 3.8+ is required. Current version: $python_version"
        exit 1
    fi
    
    print_success "All prerequisites met"
}

check_environment() {
    print_status "Validating environment configuration..."
    
    # Check required environment variables
    required_vars=(
        "POSTGRES_USER"
        "POSTGRES_PASSWORD"
        "POSTGRES_DB"
        "WORKSTATION_ID"
        "VOLUME_ENCRYPTION_PASSWORD"
    )
    
    missing_vars=()
    for var in "${required_vars[@]}"; do
        if [ -z "${!var}" ]; then
            missing_vars+=("$var")
        fi
    done
    
    if [ ${#missing_vars[@]} -ne 0 ]; then
        print_error "Missing required environment variables: ${missing_vars[*]}"
        exit 1
    fi
    
    print_success "Environment configuration validated"
}

check_external_disk() {
    print_status "Checking external disk availability..."
    
    EXTERNAL_DISK_PATH="/Volumes/DATA GOD/activity_tracker"
    
    if [ ! -d "/Volumes/DATA GOD" ]; then
        print_error "External disk '/Volumes/DATA GOD' is not mounted."
        echo ""
        echo "Please ensure the external disk is connected and mounted."
        echo "You can check available disks with: df -h"
        exit 1
    fi
    
    if [ ! -d "$EXTERNAL_DISK_PATH" ]; then
        print_warning "External disk directory structure not found."
        echo ""
        echo "Please run the external disk setup first:"
        echo "  ./scripts/setup_large_disk.sh"
        exit 1
    fi
    
    # Check available space
    available_space=$(df -h "/Volumes/DATA GOD" | tail -1 | awk '{print $4}')
    print_success "External disk is available (Free space: $available_space)"
    
    # Check PostgreSQL data directory
    POSTGRES_DATA_PATH="${EXTERNAL_DISK_PATH}/postgresql/data"
    if [ ! -d "$POSTGRES_DATA_PATH" ]; then
        print_warning "PostgreSQL data directory not found."
        echo "Creating PostgreSQL data directory..."
        mkdir -p "$POSTGRES_DATA_PATH"
        chmod 700 "$POSTGRES_DATA_PATH"
        print_success "PostgreSQL data directory created"
    fi
}

start_database() {
    print_status "Starting PostgreSQL database..."
    
    # Check if database is already running
    if docker ps --format "table {{.Names}}" | grep -q "activity_tracker_local_db"; then
        print_success "Database container already running"
        return 0
    fi
    
    # Start the database
    if docker-compose up -d local-db; then
        print_success "Database started successfully"
        
        # Wait for database to be ready
        print_status "Waiting for database to be ready..."
        for i in {1..30}; do
            if docker exec activity_tracker_local_db pg_isready -U "$POSTGRES_USER" -d "$POSTGRES_DB" &> /dev/null; then
                print_success "Database is ready"
                break
            fi
            if [ $i -eq 30 ]; then
                print_error "Database failed to start within 30 seconds"
                exit 1
            fi
            sleep 1
        done
    else
        print_error "Failed to start database"
        exit 1
    fi
}

install_dependencies() {
    print_status "Installing Python dependencies..."
    
    # Check if virtual environment exists
    if [ ! -d "venv" ]; then
        print_status "Creating virtual environment..."
        python3 -m venv venv
    fi
    
    # Activate virtual environment
    source venv/bin/activate
    
    # Install dependencies
    if pip install -r requirements.txt; then
        print_success "Python dependencies installed"
    else
        print_error "Failed to install Python dependencies"
        exit 1
    fi
}

start_agent() {
    print_status "Starting activity tracking agent..."
    
    # Check if agent is already running
    if pgrep -f "advanced_tracker.py" > /dev/null; then
        print_success "Activity tracking agent already running"
        return 0
    fi
    
    # Activate virtual environment
    source venv/bin/activate
    
    # Start the agent in background
    nohup python advanced_tracker.py > logs/agent.log 2>&1 &
    AGENT_PID=$!
    
    # Wait a moment for agent to start
    sleep 2
    
    # Check if agent started successfully
    if kill -0 $AGENT_PID 2>/dev/null; then
        print_success "Activity tracking agent started (PID: $AGENT_PID)"
        echo $AGENT_PID > .agent.pid
    else
        print_error "Failed to start activity tracking agent"
        exit 1
    fi
}

run_health_check() {
    print_status "Running health check..."
    
    # Activate virtual environment
    source venv/bin/activate
    
    if python scripts/health_check.py; then
        print_success "Health check passed"
    else
        print_warning "Health check found issues - check the output above"
    fi
}

show_status() {
    print_status "System status:"
    echo ""
    
    # Check external disk status
    if [ -d "/Volumes/DATA GOD/activity_tracker" ]; then
        available_space=$(df -h "/Volumes/DATA GOD" | tail -1 | awk '{print $4}')
        echo -e "  ${GREEN}✓${NC} External disk: Available (Free: $available_space)"
    else
        echo -e "  ${RED}✗${NC} External disk: Not available"
    fi
    
    # Check database status
    if docker ps --format "table {{.Names}}" | grep -q "activity_tracker_local_db"; then
        echo -e "  ${GREEN}✓${NC} Database: Running"
    else
        echo -e "  ${RED}✗${NC} Database: Not running"
    fi
    
    # Check agent status
    if [ -f .agent.pid ] && kill -0 $(cat .agent.pid) 2>/dev/null; then
        echo -e "  ${GREEN}✓${NC} Agent: Running (PID: $(cat .agent.pid))"
    else
        echo -e "  ${RED}✗${NC} Agent: Not running"
    fi
    
    echo ""
}

# =============================================================================
# MAIN EXECUTION
# =============================================================================

main() {
    echo "=== Activity Tracker System Startup ==="
    echo "Timestamp: $(date)"
    echo ""
    
    # Create logs directory
    mkdir -p logs
    
    # Run startup sequence
    check_prerequisites
    check_environment
    check_external_disk
    start_database
    install_dependencies
    start_agent
    
    # Wait a moment for everything to stabilize
    sleep 3
    
    # Run health check
    run_health_check
    
    # Show final status
    echo ""
    show_status
    
    echo ""
    print_success "Activity tracking system started successfully!"
    echo ""
    echo "Useful commands:"
    echo "  Check status:   ./scripts/health_check.py"
    echo "  View logs:      tail -f logs/agent.log"
    echo "  Stop system:    ./scripts/stop_system.sh"
    echo "  Unmount volume: ./scripts/unmount_volume.sh"
    echo ""
}

# =============================================================================
# SCRIPT EXECUTION
# =============================================================================

# Check if script is being sourced
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    main "$@"
fi



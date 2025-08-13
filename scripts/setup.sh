#!/bin/bash

# =============================================================================
# Activity Tracker Initial Setup Script
# =============================================================================
# This script guides users through the initial setup and configuration
# of the activity tracking system

set -e  # Exit on any error

# =============================================================================
# CONFIGURATION
# =============================================================================

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

# =============================================================================
# FUNCTIONS
# =============================================================================

print_header() {
    echo -e "${CYAN}"
    echo "╔══════════════════════════════════════════════════════════════╗"
    echo "║                 Activity Tracker Setup                       ║"
    echo "║                                                              ║"
    echo "║  Secure Multi-Point Activity Monitoring System               ║"
    echo "╚══════════════════════════════════════════════════════════════╝"
    echo -e "${NC}"
}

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

print_step() {
    echo -e "${CYAN}[STEP $1]${NC} $2"
}

check_prerequisites() {
    print_step "1" "Checking system prerequisites..."
    
    # Check if running on macOS
    if [[ "$OSTYPE" != "darwin"* ]]; then
        print_error "This system is designed for macOS only."
        print_error "Current OS: $OSTYPE"
        exit 1
    fi
    
    print_success "✓ macOS detected"
    
    # Check if Docker is installed
    if ! command -v docker &> /dev/null; then
        print_error "Docker is not installed."
        echo ""
        echo "Please install Docker Desktop from:"
        echo "  https://www.docker.com/products/docker-desktop"
        echo ""
        echo "After installation, start Docker Desktop and run this script again."
        exit 1
    fi
    
    print_success "✓ Docker found"
    
    # Check if Docker is running
    if ! docker info &> /dev/null; then
        print_error "Docker is not running."
        echo ""
        echo "Please start Docker Desktop and run this script again."
        exit 1
    fi
    
    print_success "✓ Docker is running"
    
    # Check if Python is installed
    if ! command -v python3 &> /dev/null; then
        print_error "Python 3 is not installed."
        echo ""
        echo "Please install Python 3.8+ from:"
        echo "  https://www.python.org/downloads/"
        echo ""
        echo "After installation, run this script again."
        exit 1
    fi
    
    print_success "✓ Python 3 found"
    
    # Check Python version
    python_version=$(python3 -c 'import sys; print(".".join(map(str, sys.version_info[:2])))')
    required_version="3.8"
    
    if [ "$(printf '%s\n' "$required_version" "$python_version" | sort -V | head -n1)" != "$required_version" ]; then
        print_error "Python 3.8+ is required. Current version: $python_version"
        exit 1
    fi
    
    print_success "✓ Python version $python_version (meets requirements)"
    
    echo ""
}

create_environment_file() {
    print_step "2" "Setting up environment configuration..."
    
    if [ -f .env ]; then
        print_warning "Environment file already exists."
        read -p "Do you want to overwrite it? (y/N): " -n 1 -r
        echo
        if [[ ! $REPLY =~ ^[Yy]$ ]]; then
            print_status "Using existing .env file"
            return 0
        fi
    fi
    
    echo ""
    echo "Please provide the following configuration values:"
    echo ""
    
    # Copy example file
    cp env.example .env
    
    # Get user input for configuration
    echo -e "${YELLOW}Volume Encryption Password:${NC}"
    echo "This password will be used to encrypt your activity data."
    echo "Choose a strong, memorable password."
    read -s -p "Enter password: " volume_password
    echo
    
    read -s -p "Confirm password: " volume_password_confirm
    echo
    
    if [ "$volume_password" != "$volume_password_confirm" ]; then
        print_error "Passwords do not match"
        exit 1
    fi
    
    # Update .env file with user input
    sed -i.bak "s/your_secure_volume_password_here/$volume_password/" .env
    
    echo ""
    echo -e "${YELLOW}Database Password:${NC}"
    echo "This password will be used for the PostgreSQL database."
    read -s -p "Enter database password: " db_password
    echo
    
    read -s -p "Confirm database password: " db_password_confirm
    echo
    
    if [ "$db_password" != "$db_password_confirm" ]; then
        print_error "Passwords do not match"
        exit 1
    fi
    
    # Update .env file with database password
    sed -i.bak "s/your_secure_db_password_here/$db_password/" .env
    
    echo ""
    echo -e "${YELLOW}Workstation ID:${NC}"
    echo "Enter a unique identifier for this workstation (e.g., macbook_m1_pro):"
    read -p "Workstation ID: " workstation_id
    
    # Update .env file with workstation ID
    sed -i.bak "s/macbook_m1_pro/$workstation_id/" .env
    
    # Clean up backup file
    rm -f .env.bak
    
    print_success "Environment configuration created"
    echo ""
}

create_encrypted_volume() {
    print_step "3" "Creating encrypted volume..."
    
    if [ -f "./encrypted_volumes/activity_data.dmg" ]; then
        print_warning "Encrypted volume already exists."
        read -p "Do you want to recreate it? (y/N): " -n 1 -r
        echo
        if [[ ! $REPLY =~ ^[Yy]$ ]]; then
            print_status "Using existing encrypted volume"
            return 0
        fi
    fi
    
    # Run the volume creation script
    if ./scripts/create_encrypted_volume.sh; then
        print_success "Encrypted volume created successfully"
    else
        print_error "Failed to create encrypted volume"
        exit 1
    fi
    
    echo ""
}

install_dependencies() {
    print_step "4" "Installing Python dependencies..."
    
    # Create virtual environment
    if [ ! -d "venv" ]; then
        print_status "Creating virtual environment..."
        python3 -m venv venv
    fi
    
    # Activate virtual environment
    source venv/bin/activate
    
    # Install dependencies
    print_status "Installing Python packages..."
    if pip install -r requirements.txt; then
        print_success "Python dependencies installed successfully"
    else
        print_error "Failed to install Python dependencies"
        exit 1
    fi
    
    echo ""
}

test_system() {
    print_step "5" "Testing system components..."
    
    # Test database startup
    print_status "Testing database startup..."
    if docker-compose up -d local-db; then
        print_success "Database started successfully"
        
        # Wait for database to be ready
        print_status "Waiting for database to be ready..."
        for i in {1..30}; do
            if docker exec activity_tracker_local_db pg_isready -U activity_user -d activity_tracker &> /dev/null; then
                print_success "Database is ready"
                break
            fi
            if [ $i -eq 30 ]; then
                print_error "Database failed to start within 30 seconds"
                docker-compose down
                exit 1
            fi
            sleep 1
        done
        
        # Stop database for now
        docker-compose down
        print_success "Database test completed"
    else
        print_error "Database test failed"
        exit 1
    fi
    
    echo ""
}

show_next_steps() {
    print_step "6" "Setup complete!"
    
    echo ""
    echo -e "${GREEN}✓${NC} System prerequisites verified"
    echo -e "${GREEN}✓${NC} Environment configuration created"
    echo -e "${GREEN}✓${NC} Encrypted volume created"
    echo -e "${GREEN}✓${NC} Python dependencies installed"
    echo -e "${GREEN}✓${NC} System components tested"
    echo ""
    
    echo -e "${CYAN}Next Steps:${NC}"
    echo ""
    echo "1. Start the system:"
    echo "   ${BLUE}./scripts/start_system.sh${NC}"
    echo ""
    echo "2. Check system status:"
    echo "   ${BLUE}./scripts/health_check.py${NC}"
    echo ""
    echo "3. View activity data:"
    echo "   ${BLUE}docker exec -it activity_tracker_local_db psql -U activity_user -d activity_tracker${NC}"
    echo ""
    echo "4. Stop the system:"
    echo "   ${BLUE}./scripts/stop_system.sh${NC}"
    echo ""
    
    echo -e "${YELLOW}Important Security Notes:${NC}"
    echo ""
    echo "• Keep your .env file secure and never commit it to version control"
    echo "• Store your encryption password in a secure password manager"
    echo "• Unmount the encrypted volume when not in use"
    echo "• Regularly backup your encrypted volume"
    echo ""
    
    echo -e "${CYAN}Documentation:${NC}"
    echo ""
    echo "• README.md - Complete system documentation"
    echo "• logs/ - System logs and debugging information"
    echo "• scripts/ - Management and utility scripts"
    echo ""
}

# =============================================================================
# MAIN EXECUTION
# =============================================================================

main() {
    print_header
    
    echo "This script will guide you through setting up the Activity Tracker system."
    echo "The setup process includes:"
    echo ""
    echo "1. Checking system prerequisites"
    echo "2. Creating environment configuration"
    echo "3. Setting up encrypted volume"
    echo "4. Installing Python dependencies"
    echo "5. Testing system components"
    echo ""
    
    read -p "Press Enter to continue or Ctrl+C to cancel..."
    echo ""
    
    # Run setup steps
    check_prerequisites
    create_environment_file
    create_encrypted_volume
    install_dependencies
    test_system
    show_next_steps
}

# =============================================================================
# SCRIPT EXECUTION
# =============================================================================

# Check if script is being sourced
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    main "$@"
fi
